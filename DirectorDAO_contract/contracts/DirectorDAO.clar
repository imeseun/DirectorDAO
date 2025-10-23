;; title: DirectorDAO
;; version: 1.0.0
;; summary: Board-level governance framework with compensation voting
;; description: A smart contract that enables board directors to propose and vote on compensation packages,
;;              manage board membership, and execute approved proposals.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-director (err u101))
(define-constant err-already-director (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-proposal-not-passed (err u106))
(define-constant err-already-executed (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-invalid-duration (err u109))

;; Voting thresholds
(define-constant voting-duration u144) ;; ~24 hours in blocks (assuming 10 min blocks)
(define-constant quorum-percentage u51) ;; 51% quorum required

;; data vars
;;
(define-data-var proposal-nonce uint u0)
(define-data-var total-directors uint u1) ;; Start with 1 (contract owner)

;; data maps
;;

;; Board directors
(define-map directors principal bool)

;; Compensation proposals
(define-map proposals
    uint
    {
        proposer: principal,
        recipient: principal,
        amount: uint,
        description: (string-ascii 256),
        start-block: uint,
        end-block: uint,
        yes-votes: uint,
        no-votes: uint,
        executed: bool,
        active: bool
    }
)

;; Track votes by directors on proposals
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool }
)

;; private functions
;;

;; Check if an address is a director
(define-private (is-director (address principal))
    (default-to false (map-get? directors address))
)

;; Calculate if proposal meets quorum and passes
(define-private (proposal-passes (yes-votes uint) (no-votes uint))
    (let
        (
            (total-votes (+ yes-votes no-votes))
            (total-dirs (var-get total-directors))
            (required-quorum (/ (* total-dirs quorum-percentage) u100))
        )
        (and
            (>= total-votes required-quorum)
            (> yes-votes no-votes)
        )
    )
)

;; read only functions
;;

;; Check if an address is a board director
(define-read-only (is-board-director (address principal))
    (ok (is-director address))
)

;; Get director count
(define-read-only (get-director-count)
    (ok (var-get total-directors))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get vote record
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Check if proposal voting is still active
(define-read-only (is-voting-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (ok (get active proposal))
        (err err-proposal-not-found)
    )
)

;; Get current proposal nonce
(define-read-only (get-proposal-nonce)
    (ok (var-get proposal-nonce))
)

;; public functions
;;

;; Initialize contract owner as first director
(begin
    (map-set directors contract-owner true)
)

;; Add a new board director (only contract owner can add)
(define-public (add-director (new-director principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (is-director new-director)) err-already-director)
        (map-set directors new-director true)
        (var-set total-directors (+ (var-get total-directors) u1))
        (ok true)
    )
)

;; Remove a board director (only contract owner can remove)
(define-public (remove-director (director principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-director director) err-not-director)
        (asserts! (not (is-eq director contract-owner)) err-owner-only) ;; Cannot remove contract owner
        (map-delete directors director)
        (var-set total-directors (- (var-get total-directors) u1))
        (ok true)
    )
)

;; Create a compensation proposal (only directors can propose)
(define-public (propose-compensation
    (recipient principal)
    (amount uint)
    (description (string-ascii 256))
)
    (let
        (
            (proposal-id (var-get proposal-nonce))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height voting-duration))
        )
        (asserts! (is-director tx-sender) err-not-director)
        (asserts! (> amount u0) err-invalid-amount)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            recipient: recipient,
            amount: amount,
            description: description,
            start-block: start-block,
            end-block: end-block,
            yes-votes: u0,
            no-votes: u0,
            executed: false,
            active: true
        })

        (var-set proposal-nonce (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Vote on a proposal (only directors can vote)
(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (voter-record (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
        )
        (asserts! (is-director tx-sender) err-not-director)
        (asserts! (is-none voter-record) err-already-voted)
        (asserts! (get active proposal) err-voting-closed)
        (asserts! (<= stacks-block-height (get end-block proposal)) err-voting-closed)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote-yes }
        )

        ;; Update vote counts
        (map-set proposals proposal-id
            (merge proposal {
                yes-votes: (if vote-yes
                    (+ (get yes-votes proposal) u1)
                    (get yes-votes proposal)
                ),
                no-votes: (if vote-yes
                    (get no-votes proposal)
                    (+ (get no-votes proposal) u1)
                )
            })
        )

        (ok true)
    )
)

;; Close voting on a proposal (anyone can call after voting period)
(define-public (close-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        )
        (asserts! (get active proposal) err-voting-closed)
        (asserts! (> stacks-block-height (get end-block proposal)) err-voting-closed)

        (map-set proposals proposal-id
            (merge proposal { active: false })
        )

        (ok true)
    )
)

;; Execute a passed proposal (only contract owner can execute for fund transfer)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (get executed proposal)) err-already-executed)
        (asserts! (not (get active proposal)) err-voting-closed)
        (asserts!
            (proposal-passes (get yes-votes proposal) (get no-votes proposal))
            err-proposal-not-passed
        )

        ;; Transfer compensation (using STX transfer)
        (try! (stx-transfer? (get amount proposal) tx-sender (get recipient proposal)))

        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal { executed: true })
        )

        (ok true)
    )
)
