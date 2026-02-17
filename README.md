# ProgramDAO

Conference programming governance with transparent proposal voting and weighted participant input.

ProgramDAO is a smart contract built on the Stacks blockchain that enables decentralized, on-chain governance for conference programming decisions. Registered participants — attendees, speakers, and organizers — submit proposals and cast weighted votes to collectively shape conference sessions, speaker selections, scheduling, and policy. Every vote and decision is recorded on-chain, providing full auditability and transparency.

---

## Table of Contents

- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions Documentation](#contract-functions-documentation)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)

---

## Features

- **Role-based weighted voting.** Participants are assigned one of three roles — attendee, speaker, or organizer — each carrying a different vote weight. Organizer votes count for more than attendee votes, reflecting their deeper stake in programming decisions.
- **Four proposal categories.** Proposals are organized into Session, Speaker, Schedule, and Policy categories, keeping governance structured and purpose-specific.
- **Time-bounded voting periods.** Each proposal has a fixed voting window of approximately 72 hours (432 blocks at the Stacks ~10-minute block time). Votes cannot be cast after the window closes.
- **Quorum enforcement.** A proposal cannot be executed unless the combined weighted vote total meets the minimum quorum threshold of 10. This prevents low-participation outcomes from becoming binding decisions.
- **Single-vote enforcement.** Each registered participant may cast exactly one vote per proposal. Attempts to vote twice are rejected at the contract level.
- **Permissionless execution.** Once a proposal's voting period has ended and quorum is met, any account can call `execute-proposal`. Execution does not require owner intervention.
- **Transparent vote tallies.** Live vote tallies, quorum status, and voting-window status are all readable on-chain without any state mutation.
- **Owner-controlled participant registry.** The contract owner registers participants and assigns their roles, preventing unauthorized or anonymous participation while preserving open governance within the registered group.
- **Participant deactivation.** The owner can deactivate a participant without removing their historical record, stripping their vote weight for future proposals.

---

## Technical Specifications

| Property | Value |
|---|---|
| Blockchain | Stacks |
| Language | Clarity 3 |
| Epoch | Latest |
| Clarinet SDK | @hirosystems/clarinet-sdk ^3.6.0 |
| Test Framework | Vitest + vitest-environment-clarinet |
| Stacks Transactions SDK | @stacks/transactions ^7.2.0 |
| Voting Period | 432 blocks (~72 hours) |
| Quorum Threshold | 10 weighted votes |

### Role Constants

| Role | Constant | Vote Weight |
|---|---|---|
| Attendee | `ROLE-ATTENDEE` | 1 |
| Speaker | `ROLE-SPEAKER` | 2 |
| Organizer | `ROLE-ORGANIZER` | 3 |

### Proposal Category Constants

| Category | Constant | Value |
|---|---|---|
| Session | `CATEGORY-SESSION` | 1 |
| Speaker | `CATEGORY-SPEAKER` | 2 |
| Schedule | `CATEGORY-SCHEDULE` | 3 |
| Policy | `CATEGORY-POLICY` | 4 |

### Error Codes

| Code | Constant | Meaning |
|---|---|---|
| u100 | `ERR-NOT-AUTHORIZED` | Caller is not the contract owner or participant is inactive |
| u101 | `ERR-ALREADY-REGISTERED` | Principal is already in the participant registry |
| u102 | `ERR-NOT-REGISTERED` | Principal is not in the participant registry |
| u103 | `ERR-PROPOSAL-NOT-FOUND` | No proposal exists with the given ID |
| u104 | `ERR-VOTING-CLOSED` | The voting window for this proposal has ended |
| u105 | `ERR-VOTING-OPEN` | Cannot execute a proposal whose voting window is still open |
| u106 | `ERR-ALREADY-VOTED` | This participant has already voted on this proposal |
| u107 | `ERR-INVALID-WEIGHT` | The supplied role value is not one of the three valid roles |
| u108 | `ERR-PROPOSAL-EXECUTED` | The proposal has already been executed |
| u109 | `ERR-QUORUM-NOT-MET` | Total weighted votes do not reach the quorum threshold |
| u110 | `ERR-INVALID-INPUT` | A required field is empty or an invalid category was supplied |

---

## Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/stacks/clarinet) — Install via the Hiro installer or Homebrew:

  ```bash
  brew install clarinet
  ```

- [Node.js](https://nodejs.org/) v18 or later (required for the Clarinet JS SDK test runner)

- [npm](https://www.npmjs.com/) v9 or later

### Clone the repository

```bash
git clone <repository-url>
cd ProgramDAO
```

### Install JavaScript test dependencies

```bash
cd ProgramDAO_contract
npm install
```

### Verify the Clarity contract

```bash
clarinet check
```

A clean check produces no errors or warnings.

---

## Usage Examples

The examples below use the Clarinet console (`clarinet console`) for interactive exploration, and the Clarinet JS SDK for programmatic interaction. Replace `'ST...'` addresses with real Stacks principals in production.

### Register a participant

Only the contract owner (the deploying address) can register participants.

```clarity
;; Register an organizer
(contract-call? .ProgramDAO register-participant 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u3)

;; Register a speaker
(contract-call? .ProgramDAO register-participant 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG u2)

;; Register an attendee
(contract-call? .ProgramDAO register-participant 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC u1)
```

### Submit a proposal

Any registered, active participant may submit a proposal.

```clarity
;; Submit a session proposal
(contract-call? .ProgramDAO submit-proposal
  u"Add a keynote slot on decentralized identity"
  u"We propose adding a 60-minute keynote on decentralized identity solutions to the main stage on day one."
  u1)
;; Returns: (ok u1)  — the new proposal ID
```

### Cast a vote

```clarity
;; Vote in favor of proposal 1
(contract-call? .ProgramDAO cast-vote u1 true)

;; Vote against proposal 1
(contract-call? .ProgramDAO cast-vote u1 false)
```

### Check vote tallies

```clarity
;; Snapshot the current tally for proposal 1
(contract-call? .ProgramDAO get-vote-tally u1)
;; Returns:
;; (ok {
;;   votes-for: u5,
;;   votes-against: u2,
;;   total-voters: u3,
;;   quorum-met: false,
;;   voting-open: true
;; })
```

### Execute a proposal

Once the voting period has ended and quorum is met, anyone can execute the proposal.

```clarity
(contract-call? .ProgramDAO execute-proposal u1)
;; Returns: (ok true)  — proposal passed
;; Returns: (ok false) — proposal failed (votes-against >= votes-for)
```

### Read participant info

```clarity
(contract-call? .ProgramDAO get-participant 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns:
;; (some {
;;   role: u3,
;;   vote-weight: u3,
;;   registered-at: u12345,
;;   active: true
;; })
```

### Check whether a participant has voted

```clarity
(contract-call? .ProgramDAO has-voted u1 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
;; Returns: true | false
```

---

## Contract Functions Documentation

### Public Functions

---

#### `register-participant`

```clarity
(define-public (register-participant (participant principal) (role uint))
```

Registers a new participant with the given role. Only the contract owner may call this function.

**Parameters**

| Parameter | Type | Description |
|---|---|---|
| `participant` | `principal` | The Stacks address to register |
| `role` | `uint` | One of `u1` (attendee), `u2` (speaker), or `u3` (organizer) |

**Returns** `(ok true)` on success.

**Errors**

- `ERR-NOT-AUTHORIZED` — caller is not the contract owner
- `ERR-INVALID-WEIGHT` — role is not `u1`, `u2`, or `u3`
- `ERR-ALREADY-REGISTERED` — the principal is already registered

---

#### `update-participant-role`

```clarity
(define-public (update-participant-role (participant principal) (new-role uint))
```

Changes the role (and therefore the vote weight) of an existing participant. Only the contract owner may call this function. Role changes take effect immediately for any future votes.

**Parameters**

| Parameter | Type | Description |
|---|---|---|
| `participant` | `principal` | The Stacks address of the registered participant |
| `new-role` | `uint` | One of `u1`, `u2`, or `u3` |

**Returns** `(ok true)` on success.

**Errors**

- `ERR-NOT-AUTHORIZED` — caller is not the contract owner
- `ERR-INVALID-WEIGHT` — role is not a valid value
- `ERR-NOT-REGISTERED` — participant is not in the registry

---

#### `deactivate-participant`

```clarity
(define-public (deactivate-participant (participant principal))
```

Sets a participant's `active` flag to `false`, reducing their vote weight to zero for any subsequent proposals. Historical votes are preserved. Only the contract owner may call this function.

**Parameters**

| Parameter | Type | Description |
|---|---|---|
| `participant` | `principal` | The Stacks address of the participant to deactivate |

**Returns** `(ok true)` on success.

**Errors**

- `ERR-NOT-AUTHORIZED` — caller is not the contract owner
- `ERR-NOT-REGISTERED` — participant is not in the registry

---

#### `submit-proposal`

```clarity
(define-public (submit-proposal
    (title       (string-utf8 128))
    (description (string-utf8 512))
    (category    uint))
```

Creates a new governance proposal. The caller must be a registered, active participant. The voting window begins immediately at the current block height and runs for `VOTING-PERIOD` (432) blocks.

**Parameters**

| Parameter | Type | Description |
|---|---|---|
| `title` | `(string-utf8 128)` | A non-empty title for the proposal (max 128 UTF-8 characters) |
| `description` | `(string-utf8 512)` | An optional longer description (max 512 UTF-8 characters) |
| `category` | `uint` | One of `u1` (session), `u2` (speaker), `u3` (schedule), `u4` (policy) |

**Returns** `(ok <proposal-id>)` — the new proposal ID (a `uint` starting from `u1`).

**Errors**

- `ERR-NOT-REGISTERED` — caller is not in the participant registry
- `ERR-NOT-AUTHORIZED` — caller's participant record is inactive
- `ERR-INVALID-INPUT` — category is invalid or title is empty

---

#### `cast-vote`

```clarity
(define-public (cast-vote (proposal-id uint) (vote-for bool))
```

Records a vote on a proposal. The vote is weighted by the caller's current role. Each participant may vote only once per proposal.

**Parameters**

| Parameter | Type | Description |
|---|---|---|
| `proposal-id` | `uint` | The ID of the proposal to vote on |
| `vote-for` | `bool` | `true` to vote in favor, `false` to vote against |

**Returns** `(ok true)` on success.

**Errors**

- `ERR-NOT-REGISTERED` — caller is not registered or is inactive (weight is zero)
- `ERR-PROPOSAL-NOT-FOUND` — no proposal exists with this ID
- `ERR-VOTING-CLOSED` — the voting window has ended or the proposal is already executed
- `ERR-ALREADY-VOTED` — caller has already voted on this proposal

---

#### `execute-proposal`

```clarity
(define-public (execute-proposal (proposal-id uint))
```

Finalizes a proposal after its voting period has ended. Checks that quorum is met, marks the proposal as executed, and records whether it passed. This function is permissionless — any account may call it once the conditions are satisfied.

**Parameters**

| Parameter | Type | Description |
|---|---|---|
| `proposal-id` | `uint` | The ID of the proposal to execute |

**Returns** `(ok true)` if the proposal passed (votes-for > votes-against), or `(ok false)` if it failed.

**Errors**

- `ERR-PROPOSAL-NOT-FOUND` — no proposal exists with this ID
- `ERR-VOTING-OPEN` — the voting window has not yet closed
- `ERR-PROPOSAL-EXECUTED` — this proposal has already been executed
- `ERR-QUORUM-NOT-MET` — total weighted votes are below the quorum threshold

---

### Read-Only Functions

---

#### `get-proposal`

```clarity
(define-read-only (get-proposal (proposal-id uint))
```

Returns the full proposal record, or `none` if the ID does not exist.

**Return shape**

```clarity
{
  title:           (string-utf8 128),
  description:     (string-utf8 512),
  category:        uint,
  proposer:        principal,
  created-at:      uint,
  voting-ends-at:  uint,
  votes-for:       uint,
  votes-against:   uint,
  total-voters:    uint,
  executed:        bool,
  passed:          bool
}
```

---

#### `get-participant`

```clarity
(define-read-only (get-participant (participant principal))
```

Returns the participant record for the given principal, or `none` if not registered.

**Return shape**

```clarity
{
  role:          uint,
  vote-weight:   uint,
  registered-at: uint,
  active:        bool
}
```

---

#### `has-voted`

```clarity
(define-read-only (has-voted (proposal-id uint) (voter principal))
```

Returns `true` if the given voter has cast a vote on the given proposal, `false` otherwise.

---

#### `get-vote`

```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal))
```

Returns the full vote record for a (proposal, voter) pair, or `none` if the voter has not voted.

**Return shape**

```clarity
{ voted: bool, vote: bool }
```

---

#### `get-proposal-count`

```clarity
(define-read-only (get-proposal-count)
```

Returns the total number of proposals ever submitted as a `uint`.

---

#### `get-participant-count`

```clarity
(define-read-only (get-participant-count)
```

Returns the total number of registered participants (including deactivated ones) as a `uint`.

---

#### `get-vote-tally`

```clarity
(define-read-only (get-vote-tally (proposal-id uint))
```

Returns a snapshot of the current vote state without mutating anything.

**Returns** `(ok { votes-for, votes-against, total-voters, quorum-met, voting-open })` or `ERR-PROPOSAL-NOT-FOUND`.

**Return shape**

```clarity
{
  votes-for:     uint,
  votes-against: uint,
  total-voters:  uint,
  quorum-met:    bool,
  voting-open:   bool
}
```

---

#### `voting-open?`

```clarity
(define-read-only (voting-open? (proposal-id uint))
```

Returns `true` if the voting window for the proposal is currently open (not executed and current block height is at or before `voting-ends-at`), `false` otherwise.

---

## Deployment Guide

### Local development with Clarinet

Start the Clarinet devnet environment:

```bash
cd ProgramDAO_contract
clarinet integrate
```

This brings up a local Stacks blockchain using the configuration in `settings/Devnet.toml`. The contract is deployed automatically from `contracts/ProgramDAO.clar`.

### Run tests

```bash
cd ProgramDAO_contract
npm test
```

Run tests with coverage and cost analysis:

```bash
npm run test:report
```

Watch mode (reruns on file changes):

```bash
npm run test:watch
```

### Testnet deployment

1. Ensure you have a funded Stacks testnet wallet. You can get testnet STX from the [Stacks Testnet Faucet](https://explorer.hiro.so/sandbox/faucet?chain=testnet).

2. Review and update `settings/Testnet.toml` with your deployment account details.

3. Deploy with Clarinet:

   ```bash
   clarinet deployments generate --testnet
   clarinet deployments apply --testnet
   ```

4. Confirm the deployment in the [Stacks Testnet Explorer](https://explorer.hiro.so/?chain=testnet).

### Mainnet deployment

1. Ensure your deployment wallet holds sufficient STX to cover transaction fees.

2. Review `settings/Mainnet.toml`.

3. Generate and review the deployment plan:

   ```bash
   clarinet deployments generate --mainnet
   ```

4. Apply the deployment:

   ```bash
   clarinet deployments apply --mainnet
   ```

5. Verify the contract on the [Stacks Explorer](https://explorer.hiro.so/).

> The address used to deploy the contract becomes `CONTRACT-OWNER` permanently. There is no ownership transfer mechanism, so select the deployment account carefully before deploying to mainnet.

---

## Security Notes

### Immutable contract ownership

`CONTRACT-OWNER` is set to `tx-sender` at deployment time and is stored as a constant. It cannot be changed after deployment. If the deployment key is lost or compromised, there is no recovery path for owner-restricted operations (participant registration, role updates, deactivations).

### No on-chain action enforcement

`execute-proposal` marks a proposal as passed or failed, but does not trigger any downstream on-chain action automatically. The result is informational. Off-chain processes or separate contracts must read the execution result and act on it accordingly.

### Weighted vote centralization risk

Vote weights are determined by roles that only the contract owner can assign. If the owner assigns organizer roles broadly or inappropriately, a small group of high-weight participants could dominate governance outcomes. A low quorum threshold (default: 10 weighted votes) compounds this risk on small networks.

### Quorum threshold is a fixed constant

`QUORUM-THRESHOLD` is set to `u10` at compile time and cannot be updated without redeploying the contract. Governance parameters cannot be adjusted dynamically after deployment.

### No vote delegation

Votes are tied to the `tx-sender` of each call. There is no delegation mechanism, so participants must interact with the contract directly. If a wallet is lost, its votes on open proposals remain valid but no new votes can be cast from that address.

### Proposal spam

Any registered, active participant can submit an unlimited number of proposals at no cost beyond transaction fees. There is no cooldown, deposit, or spam prevention mechanism. On networks with low transaction costs this could be exploited to flood the proposal list.

### Voting window manipulation awareness

Stacks block times average approximately 10 minutes but are not guaranteed. The 432-block voting window (~72 hours) could be shorter or longer in practice depending on network conditions.

### Static analysis

The Clarinet check-checker analysis pass is enabled in `Clarinet.toml` with `strict = false`. For production deployments, consider enabling strict mode and reviewing all analysis warnings before deployment:

```toml
[repl.analysis.check_checker]
strict = true
trusted_sender = false
trusted_caller = false
callee_filter = false
```
