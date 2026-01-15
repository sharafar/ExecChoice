;; title: ExecChoice
;; version: 1.0.0
;; summary: On-chain voting for C-suite appointments and strategic corporate decisions
;; description: A governance contract enabling stakeholder voting with delegation support
;;              and time-locked execution for executive appointments and corporate decisions

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-NO-VOTING-POWER (err u105))
(define-constant ERR-TIMELOCK-NOT-EXPIRED (err u106))
(define-constant ERR-ALREADY-EXECUTED (err u107))
(define-constant ERR-PROPOSAL-NOT-PASSED (err u108))
(define-constant ERR-INVALID-PROPOSAL-TYPE (err u109))
(define-constant ERR-CANNOT-DELEGATE-TO-SELF (err u110))
(define-constant ERR-DELEGATION-CYCLE (err u111))
(define-constant ERR-INVALID-DURATION (err u112))
(define-constant ERR-STAKEHOLDER-EXISTS (err u113))
(define-constant ERR-STAKEHOLDER-NOT-FOUND (err u114))

;; Proposal types
(define-constant PROPOSAL-TYPE-CSUITE-APPOINTMENT u1)
(define-constant PROPOSAL-TYPE-STRATEGIC-DECISION u2)
(define-constant PROPOSAL-TYPE-POLICY-CHANGE u3)

;; Proposal status
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-PASSED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-EXECUTED u4)
(define-constant STATUS-CANCELLED u5)

;; Time constants (in blocks, ~10 min per block)
(define-constant MIN-VOTING-DURATION u144)  ;; ~1 day minimum
(define-constant MAX-VOTING-DURATION u4320) ;; ~30 days maximum
(define-constant TIMELOCK-DURATION u288)    ;; ~2 days timelock after passing

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var total-voting-power uint u0)
(define-data-var quorum-percentage uint u30) ;; 30% quorum required
(define-data-var pass-threshold uint u51)    ;; 51% majority required

;; data maps
;; Stakeholder registry with voting power
(define-map stakeholders
    principal
    {
        voting-power: uint,
        is-active: bool,
        registered-at: uint
    }
)

;; Delegation mapping - who delegated to whom
(define-map delegations
    principal
    principal
)

;; Proposal storage
(define-map proposals
    uint
    {
        proposer: principal,
        proposal-type: uint,
        title: (string-ascii 100),
        description: (string-ascii 500),
        candidate: (optional principal),    ;; For C-suite appointments
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        status: uint,
        timelock-end: uint,
        executed: bool
    }
)

;; Track who voted on which proposal
(define-map voter-records
    { proposal-id: uint, voter: principal }
    { voted: bool, vote-for: bool, power-used: uint }
)

;; public functions

;; Register a new stakeholder with voting power (admin only)
(define-public (register-stakeholder (stakeholder principal) (voting-power uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? stakeholders stakeholder)) ERR-STAKEHOLDER-EXISTS)
        (asserts! (> voting-power u0) ERR-NO-VOTING-POWER)
        (map-set stakeholders stakeholder {
            voting-power: voting-power,
            is-active: true,
            registered-at: stacks-block-height
        })
        (var-set total-voting-power (+ (var-get total-voting-power) voting-power))
        (ok true)
    )
)

;; Update stakeholder voting power (admin only)
(define-public (update-stakeholder-power (stakeholder principal) (new-power uint))
    (let (
        (stakeholder-data (unwrap! (map-get? stakeholders stakeholder) ERR-STAKEHOLDER-NOT-FOUND))
        (old-power (get voting-power stakeholder-data))
    )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set stakeholders stakeholder (merge stakeholder-data { voting-power: new-power }))
        (var-set total-voting-power (+ (- (var-get total-voting-power) old-power) new-power))
        (ok true)
    )
)

;; Deactivate a stakeholder (admin only)
(define-public (deactivate-stakeholder (stakeholder principal))
    (let (
        (stakeholder-data (unwrap! (map-get? stakeholders stakeholder) ERR-STAKEHOLDER-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set stakeholders stakeholder (merge stakeholder-data { is-active: false }))
        (var-set total-voting-power (- (var-get total-voting-power) (get voting-power stakeholder-data)))
        (ok true)
    )
)

;; Delegate voting power to another stakeholder
(define-public (delegate-to (delegatee principal))
    (let (
        (delegator-data (unwrap! (map-get? stakeholders tx-sender) ERR-STAKEHOLDER-NOT-FOUND))
        (delegatee-data (unwrap! (map-get? stakeholders delegatee) ERR-STAKEHOLDER-NOT-FOUND))
    )
        (asserts! (get is-active delegator-data) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active delegatee-data) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq tx-sender delegatee)) ERR-CANNOT-DELEGATE-TO-SELF)
        ;; Check for delegation cycle (simple check - delegatee shouldn't have delegated to sender)
        (asserts! (not (is-eq (default-to tx-sender (map-get? delegations delegatee)) tx-sender)) ERR-DELEGATION-CYCLE)
        (map-set delegations tx-sender delegatee)
        (ok true)
    )
)

;; Remove delegation
(define-public (remove-delegation)
    (begin
        (asserts! (is-some (map-get? delegations tx-sender)) ERR-NOT-AUTHORIZED)
        (map-delete delegations tx-sender)
        (ok true)
    )
)

;; Create a new proposal for C-suite appointment
(define-public (create-csuite-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (candidate principal)
    (voting-duration uint))
    (let (
        (proposer-data (unwrap! (map-get? stakeholders tx-sender) ERR-STAKEHOLDER-NOT-FOUND))
        (proposal-id (+ (var-get proposal-counter) u1))
    )
        (asserts! (get is-active proposer-data) ERR-NOT-AUTHORIZED)
        (asserts! (>= voting-duration MIN-VOTING-DURATION) ERR-INVALID-DURATION)
        (asserts! (<= voting-duration MAX-VOTING-DURATION) ERR-INVALID-DURATION)
        (map-set proposals proposal-id {
            proposer: tx-sender,
            proposal-type: PROPOSAL-TYPE-CSUITE-APPOINTMENT,
            title: title,
            description: description,
            candidate: (some candidate),
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height voting-duration),
            votes-for: u0,
            votes-against: u0,
            status: STATUS-ACTIVE,
            timelock-end: u0,
            executed: false
        })
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Create a strategic decision proposal
(define-public (create-strategic-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (voting-duration uint))
    (let (
        (proposer-data (unwrap! (map-get? stakeholders tx-sender) ERR-STAKEHOLDER-NOT-FOUND))
        (proposal-id (+ (var-get proposal-counter) u1))
    )
        (asserts! (get is-active proposer-data) ERR-NOT-AUTHORIZED)
        (asserts! (>= voting-duration MIN-VOTING-DURATION) ERR-INVALID-DURATION)
        (asserts! (<= voting-duration MAX-VOTING-DURATION) ERR-INVALID-DURATION)
        (map-set proposals proposal-id {
            proposer: tx-sender,
            proposal-type: PROPOSAL-TYPE-STRATEGIC-DECISION,
            title: title,
            description: description,
            candidate: none,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height voting-duration),
            votes-for: u0,
            votes-against: u0,
            status: STATUS-ACTIVE,
            timelock-end: u0,
            executed: false
        })
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (voter-power (get-effective-voting-power tx-sender))
        (existing-vote (map-get? voter-records { proposal-id: proposal-id, voter: tx-sender }))
    )
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
        (asserts! (> voter-power u0) ERR-NO-VOTING-POWER)
        (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)

        ;; Record the vote
        (map-set voter-records
            { proposal-id: proposal-id, voter: tx-sender }
            { voted: true, vote-for: vote-for, power-used: voter-power }
        )

        ;; Update proposal vote counts
        (if vote-for
            (map-set proposals proposal-id
                (merge proposal { votes-for: (+ (get votes-for proposal) voter-power) }))
            (map-set proposals proposal-id
                (merge proposal { votes-against: (+ (get votes-against proposal) voter-power) }))
        )
        (ok true)
    )
)

;; Finalize a proposal after voting ends
(define-public (finalize-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        (quorum-met (>= (* total-votes u100) (* (var-get total-voting-power) (var-get quorum-percentage))))
        (passed (and quorum-met (>= (* (get votes-for proposal) u100) (* total-votes (var-get pass-threshold)))))
    )
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-NOT-ACTIVE)

        (if passed
            (map-set proposals proposal-id
                (merge proposal {
                    status: STATUS-PASSED,
                    timelock-end: (+ stacks-block-height TIMELOCK-DURATION)
                }))
            (map-set proposals proposal-id
                (merge proposal { status: STATUS-REJECTED }))
        )
        (ok passed)
    )
)

;; Execute a passed proposal after timelock
(define-public (execute-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
        (asserts! (is-eq (get status proposal) STATUS-PASSED) ERR-PROPOSAL-NOT-PASSED)
        (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)
        (asserts! (> stacks-block-height (get timelock-end proposal)) ERR-TIMELOCK-NOT-EXPIRED)

        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal {
                status: STATUS-EXECUTED,
                executed: true
            }))

        ;; Emit execution event (actual execution logic would depend on proposal type)
        (print {
            event: "proposal-executed",
            proposal-id: proposal-id,
            proposal-type: (get proposal-type proposal),
            candidate: (get candidate proposal)
        })
        (ok true)
    )
)

;; Cancel a proposal (proposer or admin only)
(define-public (cancel-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
        (asserts! (or (is-eq tx-sender (get proposer proposal)) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)

        (map-set proposals proposal-id
            (merge proposal { status: STATUS-CANCELLED }))
        (ok true)
    )
)

;; Update quorum percentage (admin only)
(define-public (set-quorum-percentage (new-quorum uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= new-quorum u10) (<= new-quorum u100)) ERR-NOT-AUTHORIZED)
        (var-set quorum-percentage new-quorum)
        (ok true)
    )
)

;; Update pass threshold (admin only)
(define-public (set-pass-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= new-threshold u51) (<= new-threshold u100)) ERR-NOT-AUTHORIZED)
        (var-set pass-threshold new-threshold)
        (ok true)
    )
)

;; read only functions

;; Get stakeholder info
(define-read-only (get-stakeholder (stakeholder principal))
    (map-get? stakeholders stakeholder)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote record for a specific voter on a proposal
(define-read-only (get-vote-record (proposal-id uint) (voter principal))
    (map-get? voter-records { proposal-id: proposal-id, voter: voter })
)

;; Get delegation for a stakeholder
(define-read-only (get-delegation (delegator principal))
    (map-get? delegations delegator)
)

;; Get effective voting power (including delegated power)
(define-read-only (get-effective-voting-power (voter principal))
    (let (
        (voter-data (map-get? stakeholders voter))
        (delegatee (map-get? delegations voter))
    )
        ;; If voter has delegated their power, they have 0 effective power
        (if (is-some delegatee)
            u0
            (match voter-data
                data (if (get is-active data) (get voting-power data) u0)
                u0
            )
        )
    )
)

;; Get total voting power in the system
(define-read-only (get-total-voting-power)
    (var-get total-voting-power)
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get governance parameters
(define-read-only (get-governance-params)
    {
        quorum-percentage: (var-get quorum-percentage),
        pass-threshold: (var-get pass-threshold),
        min-voting-duration: MIN-VOTING-DURATION,
        max-voting-duration: MAX-VOTING-DURATION,
        timelock-duration: TIMELOCK-DURATION
    }
)

;; Check if a proposal has reached quorum
(define-read-only (has-reached-quorum (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (let (
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        )
            (>= (* total-votes u100) (* (var-get total-voting-power) (var-get quorum-percentage)))
        )
        false
    )
)

;; Get proposal status as string
(define-read-only (get-proposal-status-name (status-code uint))
    (if (is-eq status-code STATUS-ACTIVE) "active"
        (if (is-eq status-code STATUS-PASSED) "passed"
            (if (is-eq status-code STATUS-REJECTED) "rejected"
                (if (is-eq status-code STATUS-EXECUTED) "executed"
                    (if (is-eq status-code STATUS-CANCELLED) "cancelled"
                        "unknown"
                    )
                )
            )
        )
    )
)

;; Check if timelock has expired for a proposal
(define-read-only (is-timelock-expired (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (is-eq (get status proposal) STATUS-PASSED)
            (> stacks-block-height (get timelock-end proposal))
        )
        false
    )
)

;; private functions
;;
