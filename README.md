# Treasurevault

Treasurevault is a blockchain-based interactive quest that rewards explorers for solving progressive on-chain puzzles. Each quest phase unlocks sequentially, offering hints, verification mechanisms, and STX-based rewards for correct solutions.

---

## Overview

Treasurevault operates as a gamified contract where players (explorers) register, pay a participation fee, and attempt to solve cryptographic challenges. Each phase has a unique hint, a time lock (based on block height), and a reward. When a phase is solved, the next phase becomes accessible, and successful explorers receive immediate on-chain rewards.

---

## Core Features

* Sequential puzzle unlocking with time constraints
* On-chain verification via SHA256 hashes of solutions
* Automatic STX reward transfers to successful explorers
* Leaderboards for top solvers per phase
* Manager-controlled quest setup and phase creation

---

## Constants

| Name                       | Description                                                |
| -------------------------- | ---------------------------------------------------------- |
| `UNAUTHORIZED-ERROR`       | Returned when a non-manager attempts a restricted action.  |
| `INACTIVE-QUEST-ERROR`     | Returned when the quest is not active.                     |
| `INVALID-STAGE-ERROR`      | Returned when a phase is missing or invalid.               |
| `ALREADY-COMPLETED-ERROR`  | Returned when attempting to resubmit a completed phase.    |
| `INCORRECT-SOLUTION-ERROR` | Returned for wrong solutions.                              |
| `TIME-RESTRICTED-ERROR`    | Returned if the phase is locked due to block restrictions. |
| `INSUFFICIENT-FUNDS-ERROR` | Returned when a participant cannot cover entry fees.       |

---

## Data Variables

| Variable             | Type      | Description                                               |
| -------------------- | --------- | --------------------------------------------------------- |
| `quest-manager`      | principal | Contract manager authorized to create and control quests. |
| `quest-status`       | bool      | Indicates whether the quest is active.                    |
| `active-phase`       | uint      | Current unlocked phase.                                   |
| `participation-cost` | uint      | Entry fee for explorers (default: 1 STX).                 |
| `cumulative-reward`  | uint      | Total rewards distributed across all phases.              |

---

## Data Maps

| Map                       | Key                 | Description                                                       |
| ------------------------- | ------------------- | ----------------------------------------------------------------- |
| `quest-phases`            | `uint`              | Stores each phase’s hint, hash, unlock block, reward, and status. |
| `explorer-progress`       | `principal`         | Tracks individual explorer progress, solved phases, and attempts. |
| `phase-solution-attempts` | `{phase, explorer}` | Logs solution attempts and completion times.                      |
| `phase-champions`         | `uint`              | Records up to ten fastest explorers per phase.                    |

---

## Contract Functions

### Management Functions

#### `initialize-quest`

Activates the quest, resetting all progress.
**Access:** Manager only.
**Returns:** `(ok true)`

#### `add-quest-phase (phase-id hint solution-verification unlock-block phase-reward)`

Adds a new phase with its hint, hashed solution, unlock block, and reward.
**Access:** Manager only.
**Returns:** `(ok true)`

---

### Explorer Functions

#### `register-explorer`

Registers a new explorer after transferring the participation fee to the quest manager.
**Errors:**

* `INACTIVE-QUEST-ERROR` if quest is not active.
* `INSUFFICIENT-FUNDS-ERROR` if STX transfer fails.

#### `submit-solution (phase-id solution)`

Validates an explorer’s solution against the phase’s stored hash.
If correct:

* Marks phase as completed
* Transfers the phase reward to the explorer
* Records phase completion and explorer stats
* Adds the explorer to the phase’s champion list

**Errors:**

* `INACTIVE-QUEST-ERROR`
* `INVALID-STAGE-ERROR`
* `ALREADY-COMPLETED-ERROR`
* `INCORRECT-SOLUTION-ERROR`
* `TIME-RESTRICTED-ERROR`

---

### Read-Only Functions

| Function                         | Description                                                             |
| -------------------------------- | ----------------------------------------------------------------------- |
| `get-current-hint (phase-id)`    | Returns the hint for a phase if unlocked.                               |
| `get-explorer-status (explorer)` | Displays the explorer’s progress and completed phases.                  |
| `get-phase-champions (phase-id)` | Lists the top ten explorers for a given phase.                          |
| `get-quest-stats`                | Returns overall quest state, current phase, reward pool, and entry fee. |

---

## Rewards System

* Each phase carries a defined STX reward distributed directly from the quest manager’s balance.
* Rewards are disbursed automatically upon correct solution submission.
* Cumulative rewards update with every added phase.

---

## Security and Logic Highlights

* Only the quest manager can create or modify quest phases.
* Hash-based solution verification prevents tampering.
* Time-locked phases ensure controlled release of challenges.
* Explorer progress and attempts are permanently stored on-chain.
* Rewards are handled atomically to prevent double claims.

---

## Example Flow

1. Manager initializes quest using `initialize-quest`.
2. Manager adds multiple phases with `add-quest-phase`.
3. Explorer registers using `register-explorer`.
4. Explorer checks hints using `get-current-hint`.
5. Explorer submits solutions via `submit-solution`.
6. Successful explorers receive STX rewards and leaderboard positions.

---

## Summary

Treasurevault transforms on-chain gameplay into a quest-based experience combining logic puzzles, cryptographic proofs, and real-time rewards. By integrating challenge verification, progression tracking, and automatic payouts, it delivers an engaging and transparent blockchain quest system.
