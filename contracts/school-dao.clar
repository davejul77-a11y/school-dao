;; SchoolDAO - Decentralized School Governance System
;; A blockchain-based governance system for schools enabling transparent
;; and democratic decision-making through parent and teacher voting.

;; ===================
;; CONSTANTS
;; ===================

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-INVALID-PARAMS (err u400))
(define-constant ERR-PROPOSAL-ENDED (err u410))
(define-constant ERR-PROPOSAL-ACTIVE (err u411))
(define-constant ERR-ALREADY-VOTED (err u412))
(define-constant ERR-NOT-MEMBER (err u413))
(define-constant ERR-INSUFFICIENT-QUORUM (err u414))

;; Role constants
(define-constant ROLE-PARENT "parent")
(define-constant ROLE-TEACHER "teacher")
(define-constant ROLE-ADMIN "admin")

;; Proposal status constants
(define-constant STATUS-ACTIVE "active")
(define-constant STATUS-PASSED "passed")
(define-constant STATUS-REJECTED "rejected")
(define-constant STATUS-EXPIRED "expired")

;; Governance parameters
(define-constant MIN-VOTING-PERIOD u144) ;; ~24 hours in blocks
(define-constant MAX-VOTING-PERIOD u1008) ;; ~1 week in blocks
(define-constant QUORUM-PERCENTAGE u30) ;; 30% minimum participation

;; ===================
;; DATA VARIABLES
;; ===================

;; Contract owner (deployer)
(define-data-var contract-owner principal tx-sender)

;; Global counters
(define-data-var next-proposal-id uint u1)
(define-data-var total-members uint u0)

;; ===================
;; DATA MAPS
;; ===================

;; Member registry: principal -> {role, registered-at, active}
(define-map members
  { member: principal }
  {
    role: (string-ascii 20),
    registered-at: uint,
    active: bool
  }
)

;; Proposals: proposal-id -> proposal details
(define-map proposals
  { proposal-id: uint }
  {
    proposer: principal,
    title: (string-utf8 100),
    description: (string-utf8 500),
    created-at: uint,
    voting-end: uint,
    yes-votes: uint,
    no-votes: uint,
    total-votes: uint,
    status: (string-ascii 10),
    executed: bool
  }
)

;; Vote tracking: (proposal-id, voter) -> vote-details
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote: bool, ;; true = yes, false = no
    voted-at: uint
  }
)

;; Member count by role for statistics
(define-map member-counts
  { role: (string-ascii 20) }
  { count: uint }
)

;; ===================
;; PRIVATE FUNCTIONS
;; ===================

;; Check if caller is contract owner
(define-private (is-contract-owner (caller principal))
  (is-eq caller (var-get contract-owner))
)

;; Check if caller is a registered member
(define-private (is-member (caller principal))
  (match (map-get? members { member: caller })
    member-data (get active member-data)
    false
  )
)

;; Get member role
(define-private (get-member-role (member principal))
  (match (map-get? members { member: member })
    member-data (some (get role member-data))
    none
  )
)

;; Check if proposal is active (within voting period)
(define-private (is-proposal-active (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (and
      (is-eq (get status proposal) STATUS-ACTIVE)
      (<= stacks-block-height (get voting-end proposal))
    )
    false
  )
)

;; Calculate if proposal has enough votes to meet quorum
(define-private (meets-quorum (total-votes uint))
  (let ((required-votes (/ (* (var-get total-members) QUORUM-PERCENTAGE) u100)))
    (>= total-votes required-votes)
  )
)

;; Update member count for a role
(define-private (update-member-count (role (string-ascii 20)) (delta int))
  (let ((current-count (default-to u0 (get count (map-get? member-counts { role: role })))))
    (map-set member-counts
      { role: role }
      { count: (if (> delta 0) 
                  (+ current-count (to-uint delta))
                  (if (< delta 0)
                     (if (> current-count (to-uint (- 0 delta)))
                        (- current-count (to-uint (- 0 delta)))
                        u0)
                     current-count))}
    )
  )
)

;; Check if user has already voted on proposal
(define-private (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Finalize proposal results
(define-private (finalize-proposal (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
    (let (
      (yes-votes (get yes-votes proposal))
      (no-votes (get no-votes proposal))
      (total-votes (get total-votes proposal))
      (new-status
        (if (meets-quorum total-votes)
          (if (> yes-votes no-votes)
            STATUS-PASSED
            STATUS-REJECTED)
          STATUS-EXPIRED))
    )
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { status: new-status })
      )
      (ok new-status)
    )
    ERR-NOT-FOUND
  )
)

;; ===================
;; PUBLIC FUNCTIONS
;; ===================

;; Register as a member (parent or teacher)
(define-public (register-member (role (string-ascii 20)))
  (let ((caller tx-sender))
    (asserts! (or (is-eq role ROLE-PARENT) (is-eq role ROLE-TEACHER)) ERR-INVALID-PARAMS)
    (asserts! (is-none (map-get? members { member: caller })) ERR-ALREADY-EXISTS)
    
    ;; Register the member
    (map-set members
      { member: caller }
      {
        role: role,
        registered-at: stacks-block-height,
        active: true
      }
    )
    
    ;; Update counters
    (var-set total-members (+ (var-get total-members) u1))
    (update-member-count role 1)
    
    (ok true)
  )
)

;; Deactivate member (admin only)
(define-public (deactivate-member (member principal))
  (let ((caller tx-sender))
    (asserts! (is-contract-owner caller) ERR-UNAUTHORIZED)
    (match (map-get? members { member: member })
      member-data
      (if (get active member-data)
        (begin
          (map-set members
            { member: member }
            (merge member-data { active: false })
          )
          (var-set total-members (- (var-get total-members) u1))
          (update-member-count (get role member-data) -1)
          (ok true)
        )
        ERR-NOT-FOUND
      )
      ERR-NOT-FOUND
    )
  )
)

;; Create a new proposal
(define-public (create-proposal 
  (title (string-utf8 100))
  (description (string-utf8 500))
  (voting-period uint)
)
  (let (
    (caller tx-sender)
    (proposal-id (var-get next-proposal-id))
    (voting-end (+ stacks-block-height voting-period))
  )
    ;; Validate inputs
    (asserts! (is-member caller) ERR-NOT-MEMBER)
    (asserts! (>= voting-period MIN-VOTING-PERIOD) ERR-INVALID-PARAMS)
    (asserts! (<= voting-period MAX-VOTING-PERIOD) ERR-INVALID-PARAMS)
    (asserts! (> (len title) u0) ERR-INVALID-PARAMS)
    (asserts! (> (len description) u0) ERR-INVALID-PARAMS)
    
    ;; Create proposal
    (map-set proposals
      { proposal-id: proposal-id }
      {
        proposer: caller,
        title: title,
        description: description,
        created-at: stacks-block-height,
        voting-end: voting-end,
        yes-votes: u0,
        no-votes: u0,
        total-votes: u0,
        status: STATUS-ACTIVE,
        executed: false
      }
    )
    
    ;; Increment proposal counter
    (var-set next-proposal-id (+ proposal-id u1))
    
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
  (let ((caller tx-sender))
    ;; Validate voter and proposal
    (asserts! (is-member caller) ERR-NOT-MEMBER)
    (asserts! (is-proposal-active proposal-id) ERR-PROPOSAL-ENDED)
    (asserts! (not (has-voted proposal-id caller)) ERR-ALREADY-VOTED)
    
    ;; Get current proposal data
    (match (map-get? proposals { proposal-id: proposal-id })
      proposal
      (let (
        (new-yes-votes (if support (+ (get yes-votes proposal) u1) (get yes-votes proposal)))
        (new-no-votes (if support (get no-votes proposal) (+ (get no-votes proposal) u1)))
        (new-total-votes (+ (get total-votes proposal) u1))
      )
        ;; Record the vote
        (map-set votes
          { proposal-id: proposal-id, voter: caller }
          { vote: support, voted-at: stacks-block-height }
        )
        
        ;; Update proposal vote counts
        (map-set proposals
          { proposal-id: proposal-id }
          (merge proposal {
            yes-votes: new-yes-votes,
            no-votes: new-no-votes,
            total-votes: new-total-votes
          })
        )
        
        (ok true)
      )
      ERR-NOT-FOUND
    )
  )
)

;; Close proposal and finalize results (can be called by anyone)
(define-public (close-proposal (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
    (begin
      (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-ENDED)
      (asserts! (> stacks-block-height (get voting-end proposal)) ERR-PROPOSAL-ACTIVE)
      
      (finalize-proposal proposal-id)
    )
    ERR-NOT-FOUND
  )
)

;; ===================
;; READ-ONLY FUNCTIONS
;; ===================

;; Get member information
(define-read-only (get-member (member principal))
  (map-get? members { member: member })
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Check if address is a member
(define-read-only (is-registered-member (member principal))
  (is-member member)
)

;; Get total number of members
(define-read-only (get-total-members)
  (var-get total-members)
)

;; Get member count by role
(define-read-only (get-member-count-by-role (role (string-ascii 20)))
  (default-to u0 (get count (map-get? member-counts { role: role })))
)

;; Get next proposal ID
(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

;; Check if proposal is still active
(define-read-only (is-active-proposal (proposal-id uint))
  (is-proposal-active proposal-id)
)

;; Get voting statistics for a proposal
(define-read-only (get-proposal-stats (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
    (let (
      (total-members-count (var-get total-members))
      (participation-rate (if (> total-members-count u0)
                           (/ (* (get total-votes proposal) u100) total-members-count)
                           u0))
    )
      (ok {
        yes-votes: (get yes-votes proposal),
        no-votes: (get no-votes proposal),
        total-votes: (get total-votes proposal),
        participation-rate: participation-rate,
        meets-quorum: (meets-quorum (get total-votes proposal)),
        status: (get status proposal)
      })
    )
    ERR-NOT-FOUND
  )
)

