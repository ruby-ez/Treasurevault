;; A blockchain-based quest with progressive puzzles and rewards

;; Constants
(define-constant ERR-NOT-AUTHORIZED (err u1))
(define-constant ERR-QUEST-INACTIVE (err u2))
(define-constant ERR-INVALID-PHASE (err u3))
(define-constant ERR-PHASE-COMPLETE (err u4))
(define-constant ERR-WRONG-ANSWER (err u5))
(define-constant ERR-PHASE-LOCKED (err u6))
(define-constant ERR-LOW-BALANCE (err u7))

;; Data Variables
(define-data-var game-master principal tx-sender)
(define-data-var is-active bool false)
(define-data-var current-phase-id uint u0)
(define-data-var entry-fee uint u1000000) ;; 1 STX
(define-data-var total-reward-pool uint u0)

;; Quest Phase Structure
(define-map challenge-phases
    uint
    {
        clue: (string-utf8 256),
        answer-hash: (buff 32), ;; SHA256 hash of the solution
        available-at-block: uint,
        completion-reward: uint,
        is-complete: bool
    }
)

;; Explorer Progress Tracking
(define-map player-progress
    principal
    {
        active-challenge: uint,
        solved-challenges: (list 20 uint),
        last-attempt-block: uint,
        challenges-completed: uint
    }
)

;; Explorer Solutions History
(define-map challenge-attempts
    {challenge: uint, player: principal}
    {
        total-attempts: uint,
        solved-at-block: (optional uint)
    }
)

;; Events
(define-map challenge-winners
    uint
    (list 10 {player: principal, solved-block: uint})
)

;; Authorization
(define-private (is-game-master)
    (is-eq tx-sender (var-get game-master)))

;; Quest Management Functions
(define-public (start-game)
    (begin
        (asserts! (is-game-master) ERR-NOT-AUTHORIZED)
        (var-set is-active true)
        (var-set current-phase-id u0)
        (var-set total-reward-pool u0)
        (ok true)))

(define-public (add-challenge
    (challenge-id uint)
    (clue (string-utf8 256))
    (answer-hash (buff 32))
    (available-at-block uint)
    (completion-reward uint))
    (begin
        (asserts! (is-game-master) ERR-NOT-AUTHORIZED)
        (map-set challenge-phases challenge-id
            {
                clue: clue,
                answer-hash: answer-hash,
                available-at-block: available-at-block,
                completion-reward: completion-reward,
                is-complete: false
            })
        (var-set total-reward-pool (+ (var-get total-reward-pool) completion-reward))
        (ok true)))

;; Explorer Registration
(define-public (register-player)
    (begin
        (asserts! (var-get is-active) ERR-QUEST-INACTIVE)
        ;; Require entry fee
        (try! (stx-transfer? (var-get entry-fee) tx-sender (var-get game-master)))
        
        (map-set player-progress tx-sender
            {
                active-challenge: u0,
                solved-challenges: (list),
                last-attempt-block: u0,
                challenges-completed: u0
            })
        (ok true)))

;; Gameplay Functions
(define-public (submit-answer
    (challenge-id uint)
    (answer (buff 32)))
    (let (
        (challenge (unwrap! (map-get? challenge-phases challenge-id) ERR-INVALID-PHASE))
        (player (unwrap! (map-get? player-progress tx-sender) ERR-INVALID-PHASE))
        )
        ;; Check phase availability
        (asserts! (var-get is-active) ERR-QUEST-INACTIVE)
        (asserts! (>= block-height (get available-at-block challenge)) ERR-PHASE-LOCKED)
        (asserts! (not (get is-complete challenge)) ERR-PHASE-COMPLETE)
        
        ;; Verify solution - directly compare the hashes
        (if (is-eq answer (get answer-hash challenge))
            (begin
                ;; Update phase status
                (map-set challenge-phases challenge-id
                    (merge challenge {is-complete: true}))
                
                ;; Update explorer progress
                (map-set player-progress tx-sender
                    (merge player {
                        active-challenge: (+ challenge-id u1),
                        solved-challenges: (unwrap! (as-max-len? 
                            (append (get solved-challenges player) challenge-id) u20)
                            ERR-INVALID-PHASE),
                        challenges-completed: (+ (get challenges-completed player) u1)
                    }))
                
                ;; Record solution
                (map-set challenge-attempts
                    {challenge: challenge-id, player: tx-sender}
                    {
                        total-attempts: u1,
                        solved-at-block: (some block-height)
                    })
                
                ;; Award reward
                (try! (stx-transfer? (get completion-reward challenge) (var-get game-master) tx-sender))
                
                ;; Record champion
                (match (map-get? challenge-winners challenge-id)
                    winners (map-set challenge-winners challenge-id
                        (unwrap! (as-max-len?
                            (append winners {player: tx-sender, solved-block: block-height})
                            u10)
                            ERR-INVALID-PHASE))
                    (map-set challenge-winners challenge-id
                        (list {player: tx-sender, solved-block: block-height})))
                
                (ok true))
            ERR-WRONG-ANSWER)))

;; Read-only functions
(define-read-only (get-challenge-clue (challenge-id uint))
    (match (map-get? challenge-phases challenge-id)
        challenge (if (>= block-height (get available-at-block challenge))
            (ok (get clue challenge))
            ERR-PHASE-LOCKED)
        ERR-INVALID-PHASE))

(define-read-only (get-player-status (player principal))
    (map-get? player-progress player))

(define-read-only (get-challenge-winners (challenge-id uint))
    (map-get? challenge-winners challenge-id))

(define-read-only (get-game-stats)
    {
        is-active: (var-get is-active),
        active-challenge: (var-get current-phase-id),
        reward-pool: (var-get total-reward-pool),
        registration-fee: (var-get entry-fee)
    })