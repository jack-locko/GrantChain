;; title: GrantChain
;; version: 1.0.0
;; summary: Grant distribution framework with community oversight
;; description: A decentralized grant management system that allows grant creation,
;; community voting, and transparent fund distribution with milestone-based releases.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-voting-closed (err u108))
(define-constant err-voting-active (err u109))
(define-constant err-not-approved (err u110))
(define-constant err-milestone-incomplete (err u111))

;; Grant status types
(define-constant status-proposed u1)
(define-constant status-voting u2)
(define-constant status-approved u3)
(define-constant status-active u4)
(define-constant status-completed u5)
(define-constant status-rejected u6)
(define-constant status-cancelled u7)

;; Voting parameters
(define-constant voting-period u1008) ;; ~1 week in blocks
(define-constant approval-threshold u66) ;; 66% approval required

;; data vars
(define-data-var grant-nonce uint u0)
(define-data-var total-grants-funded uint u0)
(define-data-var total-amount-distributed uint u0)

;; data maps

;; Grant structure
(define-map grants
  { grant-id: uint }
  {
    title: (string-ascii 100),
    description: (string-utf8 500),
    recipient: principal,
    total-amount: uint,
    amount-released: uint,
    status: uint,
    created-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    total-voters: uint,
    milestones-completed: uint,
    total-milestones: uint
  }
)

;; Track voter participation
(define-map votes
  { grant-id: uint, voter: principal }
  { vote: bool, voted-at: uint }
)

;; Community members (eligible voters)
(define-map community-members
  { member: principal }
  {
    is-active: bool,
    votes-cast: uint,
    joined-at: uint
  }
)

;; Milestone tracking
(define-map milestones
  { grant-id: uint, milestone-id: uint }
  {
    description: (string-utf8 200),
    amount: uint,
    is-completed: bool,
    completed-at: (optional uint),
    approved-by: (optional principal)
  }
)

;; Grant fund pool
(define-map grant-pool
  { grant-id: uint }
  { balance: uint }
)

;; read only functions

;; Get grant details
(define-read-only (get-grant (grant-id uint))
  (map-get? grants { grant-id: grant-id })
)

;; Get milestone details
(define-read-only (get-milestone (grant-id uint) (milestone-id uint))
  (map-get? milestones { grant-id: grant-id, milestone-id: milestone-id })
)

;; Get vote by voter
(define-read-only (get-vote (grant-id uint) (voter principal))
  (map-get? votes { grant-id: grant-id, voter: voter })
)

;; Check if user is community member
(define-read-only (is-community-member (member principal))
  (default-to false
    (get is-active (map-get? community-members { member: member })))
)

;; Get community member details
(define-read-only (get-community-member (member principal))
  (map-get? community-members { member: member })
)

;; Get grant pool balance
(define-read-only (get-grant-pool-balance (grant-id uint))
  (default-to u0
    (get balance (map-get? grant-pool { grant-id: grant-id })))
)

;; Get total grants funded
(define-read-only (get-total-grants-funded)
  (var-get total-grants-funded)
)

;; Get total amount distributed
(define-read-only (get-total-amount-distributed)
  (var-get total-amount-distributed)
)

;; Calculate voting result
(define-read-only (get-voting-result (grant-id uint))
  (let
    (
      (grant-data (unwrap! (get-grant grant-id) (err err-not-found)))
      (votes-for (get votes-for grant-data))
      (votes-against (get votes-against grant-data))
      (total-votes (+ votes-for votes-against))
    )
    (if (> total-votes u0)
      (ok {
        votes-for: votes-for,
        votes-against: votes-against,
        total-votes: total-votes,
        approval-percentage: (/ (* votes-for u100) total-votes),
        is-approved: (>= (/ (* votes-for u100) total-votes) approval-threshold)
      })
      (ok {
        votes-for: u0,
        votes-against: u0,
        total-votes: u0,
        approval-percentage: u0,
        is-approved: false
      })
    )
  )
)

;; public functions

;; Add community member (owner only)
(define-public (add-community-member (member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? community-members { member: member })) err-already-exists)
    (map-set community-members
      { member: member }
      {
        is-active: true,
        votes-cast: u0,
        joined-at: burn-block-height
      }
    )
    (ok true)
  )
)

;; Remove community member (owner only)
(define-public (remove-community-member (member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set community-members
      { member: member }
      {
        is-active: false,
        votes-cast: (default-to u0 (get votes-cast (map-get? community-members { member: member }))),
        joined-at: (default-to u0 (get joined-at (map-get? community-members { member: member })))
      }
    ))
  )
)

;; Create a new grant proposal
(define-public (create-grant
  (title (string-ascii 100))
  (description (string-utf8 500))
  (recipient principal)
  (total-amount uint)
  (total-milestones uint))
  (let
    (
      (new-grant-id (+ (var-get grant-nonce) u1))
    )
    (asserts! (is-community-member tx-sender) err-unauthorized)
    (asserts! (> total-amount u0) err-invalid-amount)
    (asserts! (> total-milestones u0) err-invalid-amount)

    (map-set grants
      { grant-id: new-grant-id }
      {
        title: title,
        description: description,
        recipient: recipient,
        total-amount: total-amount,
        amount-released: u0,
        status: status-proposed,
        created-at: burn-block-height,
        voting-ends-at: u0,
        votes-for: u0,
        votes-against: u0,
        total-voters: u0,
        milestones-completed: u0,
        total-milestones: total-milestones
      }
    )

    (var-set grant-nonce new-grant-id)
    (ok new-grant-id)
  )
)

;; Start voting on a grant (owner only)
(define-public (start-voting (grant-id uint))
  (let
    (
      (grant-data (unwrap! (get-grant grant-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status grant-data) status-proposed) err-invalid-status)

    (ok (map-set grants
      { grant-id: grant-id }
      (merge grant-data {
        status: status-voting,
        voting-ends-at: (+ burn-block-height voting-period)
      })
    ))
  )
)

;; Cast a vote on a grant
(define-public (vote-on-grant (grant-id uint) (vote-for bool))
  (let
    (
      (grant-data (unwrap! (get-grant grant-id) err-not-found))
      (member-data (unwrap! (get-community-member tx-sender) err-unauthorized))
    )
    (asserts! (get is-active member-data) err-unauthorized)
    (asserts! (is-eq (get status grant-data) status-voting) err-voting-closed)
    (asserts! (<= burn-block-height (get voting-ends-at grant-data)) err-voting-closed)
    (asserts! (is-none (get-vote grant-id tx-sender)) err-already-voted)

    ;; Record vote
    (map-set votes
      { grant-id: grant-id, voter: tx-sender }
      { vote: vote-for, voted-at: burn-block-height }
    )

    ;; Update grant vote counts
    (map-set grants
      { grant-id: grant-id }
      (merge grant-data {
        votes-for: (if vote-for (+ (get votes-for grant-data) u1) (get votes-for grant-data)),
        votes-against: (if vote-for (get votes-against grant-data) (+ (get votes-against grant-data) u1)),
        total-voters: (+ (get total-voters grant-data) u1)
      })
    )

    ;; Update member vote count
    (map-set community-members
      { member: tx-sender }
      (merge member-data {
        votes-cast: (+ (get votes-cast member-data) u1)
      })
    )

    (ok true)
  )
)

;; Finalize voting and determine grant status
(define-public (finalize-voting (grant-id uint))
  (let
    (
      (grant-data (unwrap! (get-grant grant-id) err-not-found))
      (voting-result (unwrap! (get-voting-result grant-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status grant-data) status-voting) err-invalid-status)
    (asserts! (> burn-block-height (get voting-ends-at grant-data)) err-voting-active)

    (ok (map-set grants
      { grant-id: grant-id }
      (merge grant-data {
        status: (if (get is-approved voting-result) status-approved status-rejected)
      })
    ))
  )
)

;; Fund a grant (anyone can contribute)
(define-public (fund-grant (grant-id uint) (amount uint))
  (let
    (
      (grant-data (unwrap! (get-grant grant-id) err-not-found))
      (current-balance (get-grant-pool-balance grant-id))
    )
    (asserts! (is-eq (get status grant-data) status-approved) err-not-approved)
    (asserts! (> amount u0) err-invalid-amount)

    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Update pool balance
    (map-set grant-pool
      { grant-id: grant-id }
      { balance: (+ current-balance amount) }
    )

    ;; Activate grant if fully funded
    (if (>= (+ current-balance amount) (get total-amount grant-data))
      (begin
        (map-set grants
          { grant-id: grant-id }
          (merge grant-data { status: status-active })
        )
        (var-set total-grants-funded (+ (var-get total-grants-funded) u1))
        (ok true)
      )
      (ok true)
    )
  )
)

;; Add milestone to a grant
(define-public (add-milestone
  (grant-id uint)
  (milestone-id uint)
  (description (string-utf8 200))
  (amount uint))
  (let
    (
      (grant-data (unwrap! (get-grant grant-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get recipient grant-data)) err-unauthorized)
    (asserts! (is-none (get-milestone grant-id milestone-id)) err-already-exists)

    (ok (map-set milestones
      { grant-id: grant-id, milestone-id: milestone-id }
      {
        description: description,
        amount: amount,
        is-completed: false,
        completed-at: none,
        approved-by: none
      }
    ))
  )
)

;; Complete a milestone and release funds
(define-public (complete-milestone (grant-id uint) (milestone-id uint))
  (let
    (
      (grant-data (unwrap! (get-grant grant-id) err-not-found))
      (milestone-data (unwrap! (get-milestone grant-id milestone-id) err-not-found))
      (pool-balance (get-grant-pool-balance grant-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status grant-data) status-active) err-invalid-status)
    (asserts! (not (get is-completed milestone-data)) err-already-exists)
    (asserts! (>= pool-balance (get amount milestone-data)) err-insufficient-funds)

    ;; Transfer funds to recipient
    (try! (as-contract (stx-transfer? (get amount milestone-data) tx-sender (get recipient grant-data))))

    ;; Update milestone
    (map-set milestones
      { grant-id: grant-id, milestone-id: milestone-id }
      (merge milestone-data {
        is-completed: true,
        completed-at: (some burn-block-height),
        approved-by: (some tx-sender)
      })
    )

    ;; Update grant
    (let
      (
        (new-milestones-completed (+ (get milestones-completed grant-data) u1))
        (new-amount-released (+ (get amount-released grant-data) (get amount milestone-data)))
      )
      (map-set grants
        { grant-id: grant-id }
        (merge grant-data {
          milestones-completed: new-milestones-completed,
          amount-released: new-amount-released,
          status: (if (is-eq new-milestones-completed (get total-milestones grant-data))
                    status-completed
                    status-active)
        })
      )

      ;; Update pool balance
      (map-set grant-pool
        { grant-id: grant-id }
        { balance: (- pool-balance (get amount milestone-data)) }
      )

      ;; Update total distributed
      (var-set total-amount-distributed (+ (var-get total-amount-distributed) (get amount milestone-data)))

      (ok true)
    )
  )
)

;; Cancel a grant (owner only)
(define-public (cancel-grant (grant-id uint))
  (let
    (
      (grant-data (unwrap! (get-grant grant-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (or
      (is-eq (get status grant-data) status-proposed)
      (is-eq (get status grant-data) status-voting)
      (is-eq (get status grant-data) status-approved))
      err-invalid-status)

    (ok (map-set grants
      { grant-id: grant-id }
      (merge grant-data { status: status-cancelled })
    ))
  )
)
