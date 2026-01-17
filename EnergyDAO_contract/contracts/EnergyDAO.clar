;; title: EnergyDAO
;; version: 1.0.0
;; summary: Decentralized energy transition governance contract
;; description: Enables community voting on green energy adoption and emission
;;              reduction targets with escrow-locked implementation funding.

;; =========================================
;; CONSTANTS
;; =========================================

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-PROPOSAL-STILL-ACTIVE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-INSUFFICIENT-FUNDS (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u107))
(define-constant ERR-FUNDS-ALREADY-RELEASED (err u108))
(define-constant ERR-INVALID-TARGET (err u109))
(define-constant ERR-MEMBER-EXISTS (err u110))
(define-constant ERR-NOT-MEMBER (err u111))
(define-constant ERR-QUORUM-NOT-MET (err u112))

;; Proposal types
(define-constant PROPOSAL-TYPE-GREEN-ENERGY u1)
(define-constant PROPOSAL-TYPE-EMISSION-REDUCTION u2)
(define-constant PROPOSAL-TYPE-FUNDING u3)

;; Voting period (blocks) - approximately 2 weeks at 10 min blocks
(define-constant VOTING-PERIOD u2016)

;; Minimum quorum percentage (30%)
(define-constant MIN-QUORUM-PERCENT u30)

;; =========================================
;; DATA VARIABLES
;; =========================================

;; Proposal counter
(define-data-var proposal-counter uint u0)

;; Total DAO members
(define-data-var total-members uint u0)

;; Total escrow balance
(define-data-var escrow-balance uint u0)

;; =========================================
;; DATA MAPS
;; =========================================

;; DAO Members with voting power
(define-map members
    principal
    {
        voting-power: uint,
        joined-at: uint
    }
)

;; Proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposal-type: uint,
        target-value: uint,
        funding-required: uint,
        start-block: uint,
        end-block: uint,
        yes-votes: uint,
        no-votes: uint,
        status: (string-ascii 20),
        funds-released: bool
    }
)

;; Vote tracking
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, power: uint }
)

;; Escrow funds per proposal
(define-map proposal-escrow
    uint
    uint
)

;; =========================================
;; PRIVATE FUNCTIONS
;; =========================================

;; Check if caller is a member
(define-private (is-member (caller principal))
    (is-some (map-get? members caller))
)

;; Get voting power of a member
(define-private (get-voting-power (member principal))
    (default-to u0
        (get voting-power (map-get? members member))
    )
)

;; Check if proposal has met quorum
(define-private (has-met-quorum (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) false))
        (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
        (total-power (* (var-get total-members) u100))
        (quorum-threshold (/ (* total-power MIN-QUORUM-PERCENT) u100))
    )
        (>= total-votes quorum-threshold)
    )
)

;; =========================================
;; PUBLIC FUNCTIONS
;; =========================================

;; Join the DAO as a member
(define-public (join-dao)
    (let (
        (caller tx-sender)
    )
        (asserts! (is-none (map-get? members caller)) ERR-MEMBER-EXISTS)
        (map-set members caller {
            voting-power: u100,
            joined-at: stacks-block-height
        })
        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
    )
)

;; Contribute funds to the DAO escrow
(define-public (contribute-to-escrow (amount uint))
    (let (
        (caller tx-sender)
    )
        (asserts! (is-member caller) ERR-NOT-MEMBER)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? amount caller (as-contract tx-sender)))
        (var-set escrow-balance (+ (var-get escrow-balance) amount))
        (ok amount)
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type uint)
    (target-value uint)
    (funding-required uint)
)
    (let (
        (caller tx-sender)
        (proposal-id (+ (var-get proposal-counter) u1))
        (start stacks-block-height)
        (end (+ stacks-block-height VOTING-PERIOD))
    )
        (asserts! (is-member caller) ERR-NOT-MEMBER)
        (asserts! (or
            (is-eq proposal-type PROPOSAL-TYPE-GREEN-ENERGY)
            (is-eq proposal-type PROPOSAL-TYPE-EMISSION-REDUCTION)
            (is-eq proposal-type PROPOSAL-TYPE-FUNDING)
        ) ERR-INVALID-TARGET)

        ;; If funding is required, ensure escrow has enough
        (asserts! (<= funding-required (var-get escrow-balance)) ERR-INSUFFICIENT-FUNDS)

        (map-set proposals proposal-id {
            proposer: caller,
            title: title,
            description: description,
            proposal-type: proposal-type,
            target-value: target-value,
            funding-required: funding-required,
            start-block: start,
            end-block: end,
            yes-votes: u0,
            no-votes: u0,
            status: "active",
            funds-released: false
        })

        ;; Lock funds in escrow for this proposal
        (if (> funding-required u0)
            (begin
                (map-set proposal-escrow proposal-id funding-required)
                (var-set escrow-balance (- (var-get escrow-balance) funding-required))
            )
            true
        )

        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let (
        (caller tx-sender)
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (voter-power (get-voting-power caller))
    )
        ;; Check membership
        (asserts! (is-member caller) ERR-NOT-MEMBER)

        ;; Check proposal is still active
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)

        ;; Check hasn't voted already
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: caller })) ERR-ALREADY-VOTED)

        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, voter: caller }
            { vote: vote-for, power: voter-power }
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                yes-votes: (if vote-for
                    (+ (get yes-votes proposal) voter-power)
                    (get yes-votes proposal)
                ),
                no-votes: (if (not vote-for)
                    (+ (get no-votes proposal) voter-power)
                    (get no-votes proposal)
                )
            })
        )

        (ok true)
    )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (yes-votes (get yes-votes proposal))
        (no-votes (get no-votes proposal))
        (funding (default-to u0 (map-get? proposal-escrow proposal-id)))
    )
        ;; Check voting period has ended
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-STILL-ACTIVE)

        ;; Check quorum was met
        (asserts! (has-met-quorum proposal-id) ERR-QUORUM-NOT-MET)

        ;; Determine outcome
        (if (> yes-votes no-votes)
            ;; Proposal approved
            (map-set proposals proposal-id
                (merge proposal { status: "approved" })
            )
            ;; Proposal rejected - return escrowed funds
            (begin
                (if (> funding u0)
                    (begin
                        (var-set escrow-balance (+ (var-get escrow-balance) funding))
                        (map-delete proposal-escrow proposal-id)
                    )
                    true
                )
                (map-set proposals proposal-id
                    (merge proposal { status: "rejected" })
                )
            )
        )

        (ok (> yes-votes no-votes))
    )
)

;; Release funds for an approved proposal
(define-public (release-funds (proposal-id uint) (recipient principal))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (funding (default-to u0 (map-get? proposal-escrow proposal-id)))
    )
        ;; Only proposer or contract owner can release
        (asserts! (or
            (is-eq tx-sender (get proposer proposal))
            (is-eq tx-sender CONTRACT-OWNER)
        ) ERR-NOT-AUTHORIZED)

        ;; Check proposal was approved
        (asserts! (is-eq (get status proposal) "approved") ERR-PROPOSAL-NOT-APPROVED)

        ;; Check funds not already released
        (asserts! (not (get funds-released proposal)) ERR-FUNDS-ALREADY-RELEASED)

        ;; Check there are funds to release
        (asserts! (> funding u0) ERR-INSUFFICIENT-FUNDS)

        ;; Transfer funds
        (try! (as-contract (stx-transfer? funding tx-sender recipient)))

        ;; Mark funds as released
        (map-set proposals proposal-id
            (merge proposal { funds-released: true })
        )
        (map-delete proposal-escrow proposal-id)

        (ok funding)
    )
)

;; =========================================
;; READ-ONLY FUNCTIONS
;; =========================================

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get member info
(define-read-only (get-member (member principal))
    (map-get? members member)
)

;; Get vote for a proposal by a voter
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get total DAO members
(define-read-only (get-total-members)
    (var-get total-members)
)

;; Get total escrow balance
(define-read-only (get-escrow-balance)
    (var-get escrow-balance)
)

;; Get escrowed funds for a proposal
(define-read-only (get-proposal-escrow (proposal-id uint))
    (default-to u0 (map-get? proposal-escrow proposal-id))
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (<= stacks-block-height (get end-block proposal))
        false
    )
)

;; Get voting results for a proposal
(define-read-only (get-voting-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (some {
            yes-votes: (get yes-votes proposal),
            no-votes: (get no-votes proposal),
            status: (get status proposal),
            quorum-met: (has-met-quorum proposal-id)
        })
        none
    )
)

;; Check if address is a member
(define-read-only (check-is-member (address principal))
    (is-some (map-get? members address))
)
