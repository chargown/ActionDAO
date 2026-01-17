;; title: ActionDAO
;; version: 1.0.0
;; summary: Climate policy voting platform for carbon reduction strategies
;; description: A decentralized governance platform for environmental action prioritization
;;              using oracle-fed emissions data and participatory governance.

;; ========================================
;; CONSTANTS
;; ========================================

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-VOTED (err u101))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u102))
(define-constant ERR-PROPOSAL-EXPIRED (err u103))
(define-constant ERR-PROPOSAL-ACTIVE (err u104))
(define-constant ERR-INVALID-PROPOSAL (err u105))
(define-constant ERR-NOT-ORACLE (err u106))
(define-constant ERR-INVALID-EMISSIONS-DATA (err u107))
(define-constant ERR-ALREADY-MEMBER (err u108))
(define-constant ERR-NOT-MEMBER (err u109))
(define-constant ERR-INSUFFICIENT-STAKE (err u110))
(define-constant ERR-PROPOSAL-NOT-ENDED (err u111))
(define-constant ERR-ALREADY-FINALIZED (err u112))

;; Proposal status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-PASSED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-EXECUTED u4)

;; Voting duration in blocks (approximately 1 week at 10-minute blocks)
(define-constant VOTING-DURATION u1008)

;; Minimum stake required to create proposals (in microSTX)
(define-constant MIN-PROPOSAL-STAKE u1000000)

;; Quorum percentage (30%)
(define-constant QUORUM-PERCENTAGE u30)

;; ========================================
;; DATA VARIABLES
;; ========================================

;; Next proposal ID
(define-data-var proposal-counter uint u0)

;; Total number of DAO members
(define-data-var total-members uint u0)

;; Total voting power in the DAO
(define-data-var total-voting-power uint u0)

;; Latest emissions data timestamp
(define-data-var latest-emissions-update uint u0)

;; Global emissions baseline (in tons CO2 equivalent)
(define-data-var emissions-baseline uint u0)

;; Current emissions reading
(define-data-var current-emissions uint u0)

;; ========================================
;; DATA MAPS
;; ========================================

;; DAO Members with their voting power (based on stake)
(define-map members
    principal
    {
        voting-power: uint,
        joined-at: uint,
        proposals-created: uint,
        votes-cast: uint
    }
)

;; Authorized oracles for emissions data
(define-map authorized-oracles principal bool)

;; Climate policy proposals
(define-map proposals
    uint
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50),
        target-reduction: uint,
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        status: uint,
        total-voters: uint,
        emissions-snapshot: uint
    }
)

;; Track individual votes on proposals
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote: bool,
        voting-power: uint,
        voted-at: uint
    }
)

;; Emissions data history (by timestamp/block)
(define-map emissions-history
    uint
    {
        emissions-level: uint,
        reported-by: principal,
        data-source: (string-ascii 100)
    }
)

;; Priority scores for different action categories
(define-map action-priorities
    (string-ascii 50)
    {
        priority-score: uint,
        last-updated: uint,
        total-proposals: uint,
        successful-proposals: uint
    }
)

;; ========================================
;; AUTHORIZATION FUNCTIONS
;; ========================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if caller is authorized oracle
(define-private (is-authorized-oracle)
    (default-to false (map-get? authorized-oracles tx-sender))
)

;; Check if caller is a member
(define-private (is-member (account principal))
    (is-some (map-get? members account))
)

;; ========================================
;; ORACLE MANAGEMENT FUNCTIONS
;; ========================================

;; Add an authorized oracle (owner only)
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-oracles oracle true))
    )
)

;; Remove an authorized oracle (owner only)
(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (ok (map-delete authorized-oracles oracle))
    )
)

;; Submit emissions data (oracle only)
(define-public (submit-emissions-data
    (emissions-level uint)
    (data-source (string-ascii 100)))
    (begin
        (asserts! (is-authorized-oracle) ERR-NOT-ORACLE)
        (asserts! (> emissions-level u0) ERR-INVALID-EMISSIONS-DATA)

        ;; Store in history
        (map-set emissions-history stacks-block-height
            {
                emissions-level: emissions-level,
                reported-by: tx-sender,
                data-source: data-source
            }
        )

        ;; Update current emissions
        (var-set current-emissions emissions-level)
        (var-set latest-emissions-update stacks-block-height)

        ;; Set baseline if not set
        (if (is-eq (var-get emissions-baseline) u0)
            (var-set emissions-baseline emissions-level)
            false
        )

        (ok emissions-level)
    )
)

;; ========================================
;; MEMBERSHIP FUNCTIONS
;; ========================================

;; Join the DAO with initial stake
(define-public (join-dao)
    (let
        (
            (current-member (map-get? members tx-sender))
        )
        (asserts! (is-none current-member) ERR-ALREADY-MEMBER)

        ;; Register member with base voting power
        (map-set members tx-sender
            {
                voting-power: u1,
                joined-at: stacks-block-height,
                proposals-created: u0,
                votes-cast: u0
            }
        )

        ;; Update totals
        (var-set total-members (+ (var-get total-members) u1))
        (var-set total-voting-power (+ (var-get total-voting-power) u1))

        (ok true)
    )
)

;; Increase voting power through additional stake
(define-public (increase-stake (additional-power uint))
    (let
        (
            (member-data (unwrap! (map-get? members tx-sender) ERR-NOT-MEMBER))
            (current-power (get voting-power member-data))
            (new-power (+ current-power additional-power))
        )
        (map-set members tx-sender
            (merge member-data { voting-power: new-power })
        )

        (var-set total-voting-power (+ (var-get total-voting-power) additional-power))

        (ok new-power)
    )
)

;; ========================================
;; PROPOSAL FUNCTIONS
;; ========================================

;; Create a new climate policy proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (target-reduction uint))
    (let
        (
            (member-data (unwrap! (map-get? members tx-sender) ERR-NOT-MEMBER))
            (proposal-id (var-get proposal-counter))
            (current-block stacks-block-height)
        )

        ;; Validate inputs
        (asserts! (> (len title) u0) ERR-INVALID-PROPOSAL)
        (asserts! (> target-reduction u0) ERR-INVALID-PROPOSAL)

        ;; Create the proposal
        (map-set proposals proposal-id
            {
                creator: tx-sender,
                title: title,
                description: description,
                category: category,
                target-reduction: target-reduction,
                start-block: current-block,
                end-block: (+ current-block VOTING-DURATION),
                votes-for: u0,
                votes-against: u0,
                status: STATUS-ACTIVE,
                total-voters: u0,
                emissions-snapshot: (var-get current-emissions)
            }
        )

        ;; Update member stats
        (map-set members tx-sender
            (merge member-data
                { proposals-created: (+ (get proposals-created member-data) u1) }
            )
        )

        ;; Update category stats
        (match (map-get? action-priorities category)
            existing-priority
                (map-set action-priorities category
                    (merge existing-priority
                        { total-proposals: (+ (get total-proposals existing-priority) u1) }
                    )
                )
            (map-set action-priorities category
                {
                    priority-score: u50,
                    last-updated: current-block,
                    total-proposals: u1,
                    successful-proposals: u0
                }
            )
        )

        ;; Increment counter
        (var-set proposal-counter (+ proposal-id u1))

        (ok proposal-id)
    )
)

;; ========================================
;; VOTING FUNCTIONS
;; ========================================

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (member-data (unwrap! (map-get? members tx-sender) ERR-NOT-MEMBER))
            (voter-power (get voting-power member-data))
            (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
        )

        ;; Check proposal is active
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-EXPIRED)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)

        ;; Check hasn't voted already
        (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            {
                vote: vote-for,
                voting-power: voter-power,
                voted-at: stacks-block-height
            }
        )

        ;; Update proposal tallies
        (map-set proposals proposal-id
            (merge proposal
                {
                    votes-for: (if vote-for
                        (+ (get votes-for proposal) voter-power)
                        (get votes-for proposal)),
                    votes-against: (if vote-for
                        (get votes-against proposal)
                        (+ (get votes-against proposal) voter-power)),
                    total-voters: (+ (get total-voters proposal) u1)
                }
            )
        )

        ;; Update member stats
        (map-set members tx-sender
            (merge member-data
                { votes-cast: (+ (get votes-cast member-data) u1) }
            )
        )

        (ok true)
    )
)

;; ========================================
;; PROPOSAL FINALIZATION
;; ========================================

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (total-power (var-get total-voting-power))
            (votes-for (get votes-for proposal))
            (votes-against (get votes-against proposal))
            (total-votes (+ votes-for votes-against))
            (quorum-threshold (/ (* total-power QUORUM-PERCENTAGE) u100))
            (category (get category proposal))
        )

        ;; Check voting period has ended
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-NOT-ENDED)

        ;; Check not already finalized
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-ALREADY-FINALIZED)

        ;; Determine outcome
        (if (and (>= total-votes quorum-threshold) (> votes-for votes-against))
            ;; Proposal passed
            (begin
                (map-set proposals proposal-id
                    (merge proposal { status: STATUS-PASSED })
                )
                ;; Update category priority
                (match (map-get? action-priorities category)
                    priority-data
                        (map-set action-priorities category
                            (merge priority-data
                                {
                                    priority-score: (+ (get priority-score priority-data) u10),
                                    successful-proposals: (+ (get successful-proposals priority-data) u1),
                                    last-updated: stacks-block-height
                                }
                            )
                        )
                    false
                )
                (ok STATUS-PASSED)
            )
            ;; Proposal rejected
            (begin
                (map-set proposals proposal-id
                    (merge proposal { status: STATUS-REJECTED })
                )
                (ok STATUS-REJECTED)
            )
        )
    )
)

;; ========================================
;; READ-ONLY FUNCTIONS
;; ========================================

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get member details
(define-read-only (get-member (account principal))
    (map-get? members account)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get current emissions data
(define-read-only (get-current-emissions)
    {
        current: (var-get current-emissions),
        baseline: (var-get emissions-baseline),
        last-update: (var-get latest-emissions-update)
    }
)

;; Calculate emissions reduction percentage
(define-read-only (get-emissions-reduction)
    (let
        (
            (baseline (var-get emissions-baseline))
            (current (var-get current-emissions))
        )
        (if (and (> baseline u0) (> current u0))
            (if (> baseline current)
                (/ (* (- baseline current) u100) baseline)
                u0
            )
            u0
        )
    )
)

;; Get action category priority
(define-read-only (get-action-priority (category (string-ascii 50)))
    (map-get? action-priorities category)
)

;; Get total proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get DAO statistics
(define-read-only (get-dao-stats)
    {
        total-members: (var-get total-members),
        total-voting-power: (var-get total-voting-power),
        total-proposals: (var-get proposal-counter),
        current-emissions: (var-get current-emissions),
        emissions-baseline: (var-get emissions-baseline)
    }
)

;; Check if proposal is still active for voting
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (is-eq (get status proposal) STATUS-ACTIVE)
            (<= stacks-block-height (get end-block proposal))
        )
        false
    )
)

;; Get emissions history for a specific block
(define-read-only (get-emissions-at-block (target-block uint))
    (map-get? emissions-history target-block)
)

;; Check if an address is an authorized oracle
(define-read-only (is-oracle (address principal))
    (default-to false (map-get? authorized-oracles address))
)

;; Get voting results for a proposal
(define-read-only (get-voting-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (some {
                votes-for: (get votes-for proposal),
                votes-against: (get votes-against proposal),
                total-voters: (get total-voters proposal),
                status: (get status proposal),
                quorum-reached: (>=
                    (+ (get votes-for proposal) (get votes-against proposal))
                    (/ (* (var-get total-voting-power) QUORUM-PERCENTAGE) u100)
                )
            })
        none
    )
)
