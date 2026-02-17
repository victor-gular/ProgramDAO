;; title: ProgramDAO
;; version: 1.0.0
;; summary: Conference programming governance DAO
;; description: Transparent proposal voting and weighted participant input for
;;              managing conference sessions, speakers, and scheduling decisions.

;; ============================================================
;; CONSTANTS
;; ============================================================

(define-constant CONTRACT-OWNER tx-sender)

;; Error codes
(define-constant ERR-NOT-AUTHORIZED       (err u100))
(define-constant ERR-ALREADY-REGISTERED  (err u101))
(define-constant ERR-NOT-REGISTERED      (err u102))
(define-constant ERR-PROPOSAL-NOT-FOUND  (err u103))
(define-constant ERR-VOTING-CLOSED       (err u104))
(define-constant ERR-VOTING-OPEN         (err u105))
(define-constant ERR-ALREADY-VOTED       (err u106))
(define-constant ERR-INVALID-WEIGHT      (err u107))
(define-constant ERR-PROPOSAL-EXECUTED   (err u108))
(define-constant ERR-QUORUM-NOT-MET      (err u109))
(define-constant ERR-INVALID-INPUT       (err u110))

;; Proposal categories
(define-constant CATEGORY-SESSION    u1)
(define-constant CATEGORY-SPEAKER    u2)
(define-constant CATEGORY-SCHEDULE   u3)
(define-constant CATEGORY-POLICY     u4)

;; Participant roles (determine vote weight)
;; Attendee  = weight 1
;; Speaker   = weight 2
;; Organizer = weight 3
(define-constant ROLE-ATTENDEE   u1)
(define-constant ROLE-SPEAKER    u2)
(define-constant ROLE-ORGANIZER  u3)

;; Voting duration: ~72 hours at ~10 min/block
(define-constant VOTING-PERIOD u432)

;; Quorum: minimum total weighted votes for a proposal to be executable
(define-constant QUORUM-THRESHOLD u10)

;; ============================================================
;; DATA VARS
;; ============================================================

(define-data-var proposal-count uint u0)
(define-data-var participant-count uint u0)

;; ============================================================
;; DATA MAPS
;; ============================================================

;; Participant registry: principal -> participant info
(define-map participants
  { participant: principal }
  {
    role:         uint,   ;; ROLE-ATTENDEE | ROLE-SPEAKER | ROLE-ORGANIZER
    vote-weight:  uint,   ;; mirrors role value for clarity
    registered-at: uint,  ;; block height at registration
    active:       bool
  }
)

;; Proposals
(define-map proposals
  { proposal-id: uint }
  {
    title:           (string-utf8 128),
    description:     (string-utf8 512),
    category:        uint,
    proposer:        principal,
    created-at:      uint,   ;; block height
    voting-ends-at:  uint,   ;; block height
    votes-for:       uint,   ;; weighted yes votes
    votes-against:   uint,   ;; weighted no votes
    total-voters:    uint,   ;; number of unique voters
    executed:        bool,
    passed:          bool
  }
)

;; Track whether a participant has voted on a given proposal
(define-map votes-cast
  { proposal-id: uint, voter: principal }
  { voted: bool, vote: bool }  ;; vote: true = for, false = against
)

;; ============================================================
;; PRIVATE HELPERS
;; ============================================================

(define-private (get-vote-weight (participant principal))
  (match (map-get? participants { participant: participant })
    p (if (get active p) (get vote-weight p) u0)
    u0
  )
)

(define-private (is-voting-open (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    p (and
        (not (get executed p))
        (<= stacks-block-height (get voting-ends-at p))
      )
    false
  )
)

(define-private (is-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

;; ============================================================
;; PARTICIPANT MANAGEMENT
;; ============================================================

;; Register a new participant with a specified role.
;; Only the contract owner can assign roles.
(define-public (register-participant (participant principal) (role uint))
  (begin
    (asserts! (is-owner) ERR-NOT-AUTHORIZED)
    (asserts! (or (is-eq role ROLE-ATTENDEE)
                  (is-eq role ROLE-SPEAKER)
                  (is-eq role ROLE-ORGANIZER))
              ERR-INVALID-WEIGHT)
    (asserts! (is-none (map-get? participants { participant: participant }))
              ERR-ALREADY-REGISTERED)
    (map-set participants
      { participant: participant }
      {
        role:          role,
        vote-weight:   role,   ;; weight == role constant value
        registered-at: stacks-block-height,
        active:        true
      }
    )
    (var-set participant-count (+ (var-get participant-count) u1))
    (ok true)
  )
)

;; Update an existing participant's role (owner only).
(define-public (update-participant-role (participant principal) (new-role uint))
  (begin
    (asserts! (is-owner) ERR-NOT-AUTHORIZED)
    (asserts! (or (is-eq new-role ROLE-ATTENDEE)
                  (is-eq new-role ROLE-SPEAKER)
                  (is-eq new-role ROLE-ORGANIZER))
              ERR-INVALID-WEIGHT)
    (match (map-get? participants { participant: participant })
      p (begin
          (map-set participants
            { participant: participant }
            (merge p { role: new-role, vote-weight: new-role })
          )
          (ok true)
        )
      ERR-NOT-REGISTERED
    )
  )
)

;; Deactivate a participant (owner only).
(define-public (deactivate-participant (participant principal))
  (begin
    (asserts! (is-owner) ERR-NOT-AUTHORIZED)
    (match (map-get? participants { participant: participant })
      p (begin
          (map-set participants
            { participant: participant }
            (merge p { active: false })
          )
          (ok true)
        )
      ERR-NOT-REGISTERED
    )
  )
)

;; ============================================================
;; PROPOSALS
;; ============================================================

;; Submit a new governance proposal.
;; Any registered, active participant may submit.
(define-public (submit-proposal
    (title       (string-utf8 128))
    (description (string-utf8 512))
    (category    uint))
  (let
    (
      (proposer    tx-sender)
      (p-info      (unwrap! (map-get? participants { participant: proposer })
                            ERR-NOT-REGISTERED))
      (new-id      (+ (var-get proposal-count) u1))
    )
    (asserts! (get active p-info) ERR-NOT-AUTHORIZED)
    (asserts! (or (is-eq category CATEGORY-SESSION)
                  (is-eq category CATEGORY-SPEAKER)
                  (is-eq category CATEGORY-SCHEDULE)
                  (is-eq category CATEGORY-POLICY))
              ERR-INVALID-INPUT)
    (asserts! (> (len title) u0) ERR-INVALID-INPUT)
    (map-set proposals
      { proposal-id: new-id }
      {
        title:          title,
        description:    description,
        category:       category,
        proposer:       proposer,
        created-at:     stacks-block-height,
        voting-ends-at: (+ stacks-block-height VOTING-PERIOD),
        votes-for:      u0,
        votes-against:  u0,
        total-voters:   u0,
        executed:       false,
        passed:         false
      }
    )
    (var-set proposal-count new-id)
    (ok new-id)
  )
)

;; Cast a vote on an open proposal.
;; Vote weight is determined by the participant's role.
(define-public (cast-vote (proposal-id uint) (vote-for bool))
  (let
    (
      (voter     tx-sender)
      (weight    (get-vote-weight voter))
      (proposal  (unwrap! (map-get? proposals { proposal-id: proposal-id })
                          ERR-PROPOSAL-NOT-FOUND))
    )
    ;; Voter must be a registered, active participant
    (asserts! (> weight u0) ERR-NOT-REGISTERED)
    ;; Voting window must be open
    (asserts! (is-voting-open proposal-id) ERR-VOTING-CLOSED)
    ;; Must not have voted already
    (asserts! (is-none (map-get? votes-cast { proposal-id: proposal-id, voter: voter }))
              ERR-ALREADY-VOTED)
    ;; Record the vote
    (map-set votes-cast
      { proposal-id: proposal-id, voter: voter }
      { voted: true, vote: vote-for }
    )
    ;; Update proposal tallies
    (if vote-for
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal {
          votes-for:    (+ (get votes-for proposal) weight),
          total-voters: (+ (get total-voters proposal) u1)
        })
      )
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal {
          votes-against: (+ (get votes-against proposal) weight),
          total-voters:  (+ (get total-voters proposal) u1)
        })
      )
    )
    (ok true)
  )
)

;; Execute a proposal after its voting period has ended.
;; Marks it as executed and records whether it passed.
;; Anyone may call this once voting closes.
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id })
                         ERR-PROPOSAL-NOT-FOUND))
    )
    ;; Voting must have ended
    (asserts! (> stacks-block-height (get voting-ends-at proposal)) ERR-VOTING-OPEN)
    ;; Cannot execute twice
    (asserts! (not (get executed proposal)) ERR-PROPOSAL-EXECUTED)
    ;; Must meet quorum
    (asserts! (>= (+ (get votes-for proposal) (get votes-against proposal))
                  QUORUM-THRESHOLD)
              ERR-QUORUM-NOT-MET)
    (let
      (
        (did-pass (> (get votes-for proposal) (get votes-against proposal)))
      )
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { executed: true, passed: did-pass })
      )
      (ok did-pass)
    )
  )
)

;; ============================================================
;; READ-ONLY FUNCTIONS
;; ============================================================

;; Get full proposal details.
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get participant info.
(define-read-only (get-participant (participant principal))
  (map-get? participants { participant: participant })
)

;; Check whether a participant has voted on a proposal.
(define-read-only (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? votes-cast { proposal-id: proposal-id, voter: voter }))
)

;; Get the vote record for a specific (proposal, voter) pair.
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes-cast { proposal-id: proposal-id, voter: voter })
)

;; Return the total number of proposals ever submitted.
(define-read-only (get-proposal-count)
  (var-get proposal-count)
)

;; Return the total number of registered participants.
(define-read-only (get-participant-count)
  (var-get participant-count)
)

;; Snapshot current vote tallies without mutating state.
(define-read-only (get-vote-tally (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    p (ok {
        votes-for:     (get votes-for p),
        votes-against: (get votes-against p),
        total-voters:  (get total-voters p),
        quorum-met:    (>= (+ (get votes-for p) (get votes-against p)) QUORUM-THRESHOLD),
        voting-open:   (and (not (get executed p)) (<= stacks-block-height (get voting-ends-at p)))
      })
    ERR-PROPOSAL-NOT-FOUND
  )
)

;; Check whether the voting period for a proposal is still open.
(define-read-only (voting-open? (proposal-id uint))
  (is-voting-open proposal-id)
)
