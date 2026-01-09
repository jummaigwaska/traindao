;; TrainDAO - Smart AI Training Bounties Contract
;; A decentralized platform for incentivizing AI research and training contributions
;; Contributors submit training data, models, and research to earn STX rewards
;; Community validators ensure quality and approve submissions for rewards

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u1))
(define-constant ERR-BOUNTY-NOT-FOUND (err u2))
(define-constant ERR-CONTRIBUTION-NOT-FOUND (err u3))
(define-constant ERR-BOUNTY-EXPIRED (err u4))
(define-constant ERR-ALREADY-VALIDATED (err u5))
(define-constant ERR-INSUFFICIENT-BALANCE (err u6))
(define-constant ERR-BOUNTY-COMPLETED (err u7))
(define-constant ERR-INVALID-SCORE (err u8))
(define-constant ERR-SELF-VALIDATION (err u9))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u10))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-BOUNTY-AMOUNT u100000) ;; 0.1 STX minimum
(define-constant VALIDATOR-FEE-PERCENT u5) ;; 5% for validators
(define-constant PLATFORM-FEE-PERCENT u2) ;; 2% for platform
(define-constant MIN-VALIDATION-SCORE u60) ;; Minimum score to approve
(define-constant MIN-VALIDATOR-REPUTATION u100) ;; Minimum reputation to validate

;; Data variables
(define-data-var next-bounty-id uint u1)
(define-data-var next-contribution-id uint u1)
(define-data-var total-platform-fees uint u0)

;; Bounty status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-COMPLETED u2)
(define-constant STATUS-EXPIRED u3)

;; Contribution status constants
(define-constant CONTRIB-PENDING u1)
(define-constant CONTRIB-APPROVED u2)
(define-constant CONTRIB-REJECTED u3)

;; Data maps
(define-map bounties
  { bounty-id: uint }
  {
    creator: principal,
    title: (string-ascii 200),
    description: (string-ascii 1000),
    reward-amount: uint,
    deadline: uint,
    status: uint,
    winner-contribution: (optional uint),
    created-at: uint
  }
)

(define-map contributions
  { contribution-id: uint }
  {
    bounty-id: uint,
    contributor: principal,
    content-hash: (string-ascii 200),
    description: (string-ascii 500),
    validation-score: uint,
    validator: (optional principal),
    status: uint,
    submitted-at: uint,
    validated-at: (optional uint)
  }
)

(define-map user-stats
  { user: principal }
  {
    total-contributions: uint,
    approved-contributions: uint,
    total-rewards: uint,
    reputation-score: uint,
    total-validations: uint
  }
)

(define-map user-bounties
  { user: principal }
  {
    created-bounties: uint,
    total-spent: uint
  }
)

;; Helper functions
(define-private (get-current-time)
  stacks-block-height
)

(define-private (is-bounty-expired (deadline uint))
  (> (get-current-time) deadline)
)

(define-private (calculate-validator-fee (amount uint))
  (/ (* amount VALIDATOR-FEE-PERCENT) u100)
)

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount PLATFORM-FEE-PERCENT) u100)
)

(define-private (calculate-contributor-reward (amount uint))
  (- amount (+ (calculate-validator-fee amount) (calculate-platform-fee amount)))
)

;; Initialize user stats if they don't exist
(define-private (ensure-user-stats (user principal))
  (match (map-get? user-stats { user: user })
    stats true
    (begin
      (map-set user-stats { user: user }
        {
          total-contributions: u0,
          approved-contributions: u0,
          total-rewards: u0,
          reputation-score: u50, ;; Starting reputation
          total-validations: u0
        }
      )
      true
    )
  )
)

(define-private (ensure-user-bounties (user principal))
  (match (map-get? user-bounties { user: user })
    user-bounty-data true
    (begin
      (map-set user-bounties { user: user }
        {
          created-bounties: u0,
          total-spent: u0
        }
      )
      true
    )
  )
)

;; Public functions

;; Create a new AI training bounty
(define-public (create-bounty (title (string-ascii 200)) (reward-amount uint) (deadline-blocks uint) (description (string-ascii 1000)))
  (let (
    (bounty-id (var-get next-bounty-id))
    (creator tx-sender)
    (deadline (+ (get-current-time) deadline-blocks))
  )
    (asserts! (>= reward-amount MIN-BOUNTY-AMOUNT) ERR-INSUFFICIENT-BALANCE)
    
    ;; Transfer reward amount to contract
    (try! (stx-transfer? reward-amount creator (as-contract tx-sender)))
    
    ;; Create bounty
    (map-set bounties { bounty-id: bounty-id }
      {
        creator: creator,
        title: title,
        description: description,
        reward-amount: reward-amount,
        deadline: deadline,
        status: STATUS-ACTIVE,
        winner-contribution: none,
        created-at: (get-current-time)
      }
    )
    
    ;; Update user bounties
    (ensure-user-bounties creator)
    (match (map-get? user-bounties { user: creator })
      user-data
      (map-set user-bounties { user: creator }
        {
          created-bounties: (+ (get created-bounties user-data) u1),
          total-spent: (+ (get total-spent user-data) reward-amount)
        }
      )
      false ;; Should never happen due to ensure-user-bounties
    )
    
    ;; Increment next bounty ID
    (var-set next-bounty-id (+ bounty-id u1))
    
    (ok bounty-id)
  )
)

;; Submit a contribution to a bounty
(define-public (submit-contribution (bounty-id uint) (content-hash (string-ascii 200)) (description (string-ascii 500)))
  (let (
    (contribution-id (var-get next-contribution-id))
    (contributor tx-sender)
    (bounty (unwrap! (map-get? bounties { bounty-id: bounty-id }) ERR-BOUNTY-NOT-FOUND))
  )
    ;; Validate bounty is active and not expired
    (asserts! (is-eq (get status bounty) STATUS-ACTIVE) ERR-BOUNTY-COMPLETED)
    (asserts! (not (is-bounty-expired (get deadline bounty))) ERR-BOUNTY-EXPIRED)
    
    ;; Create contribution
    (map-set contributions { contribution-id: contribution-id }
      {
        bounty-id: bounty-id,
        contributor: contributor,
        content-hash: content-hash,
        description: description,
        validation-score: u0,
        validator: none,
        status: CONTRIB-PENDING,
        submitted-at: (get-current-time),
        validated-at: none
      }
    )
    
    ;; Update user stats
    (ensure-user-stats contributor)
    (match (map-get? user-stats { user: contributor })
      stats
      (map-set user-stats { user: contributor }
        (merge stats { total-contributions: (+ (get total-contributions stats) u1) })
      )
      false ;; Should never happen due to ensure-user-stats
    )
    
    ;; Increment next contribution ID
    (var-set next-contribution-id (+ contribution-id u1))
    
    (ok contribution-id)
  )
)

;; Validate a contribution (community validation)
(define-public (validate-contribution (contribution-id uint) (score uint) (feedback (string-ascii 300)))
  (let (
    (validator tx-sender)
    (contribution (unwrap! (map-get? contributions { contribution-id: contribution-id }) ERR-CONTRIBUTION-NOT-FOUND))
    (bounty (unwrap! (map-get? bounties { bounty-id: (get bounty-id contribution) }) ERR-BOUNTY-NOT-FOUND))
    (contributor (get contributor contribution))
  )
    ;; Ensure validator has sufficient reputation
    (ensure-user-stats validator)
    (let ((validator-stats (unwrap! (map-get? user-stats { user: validator }) ERR-INSUFFICIENT-REPUTATION)))
      (asserts! (>= (get reputation-score validator-stats) MIN-VALIDATOR-REPUTATION) ERR-INSUFFICIENT-REPUTATION)
    )
    
    ;; Validate constraints
    (asserts! (not (is-eq validator contributor)) ERR-SELF-VALIDATION)
    (asserts! (is-eq (get status contribution) CONTRIB-PENDING) ERR-ALREADY-VALIDATED)
    (asserts! (<= score u100) ERR-INVALID-SCORE)
    (asserts! (not (is-bounty-expired (get deadline bounty))) ERR-BOUNTY-EXPIRED)
    
    ;; Update contribution with validation
    (let ((new-status (if (>= score MIN-VALIDATION-SCORE) CONTRIB-APPROVED CONTRIB-REJECTED)))
      (map-set contributions { contribution-id: contribution-id }
        (merge contribution {
          validation-score: score,
          validator: (some validator),
          status: new-status,
          validated-at: (some (get-current-time))
        })
      )
      
      ;; If approved, process rewards
      (if (is-eq new-status CONTRIB-APPROVED)
        (begin
          ;; Update bounty status and winner
          (map-set bounties { bounty-id: (get bounty-id contribution) }
            (merge bounty {
              status: STATUS-COMPLETED,
              winner-contribution: (some contribution-id)
            })
          )
          
          ;; Calculate and distribute rewards
          (let (
            (reward-amount (get reward-amount bounty))
            (contributor-reward (calculate-contributor-reward reward-amount))
            (validator-fee (calculate-validator-fee reward-amount))
            (platform-fee (calculate-platform-fee reward-amount))
          )
            ;; Pay contributor
            (try! (as-contract (stx-transfer? contributor-reward tx-sender contributor)))
            ;; Pay validator
            (try! (as-contract (stx-transfer? validator-fee tx-sender validator)))
            ;; Update platform fees
            (var-set total-platform-fees (+ (var-get total-platform-fees) platform-fee))
            
            ;; Update contributor stats
            (ensure-user-stats contributor)
            (match (map-get? user-stats { user: contributor })
              stats
              (map-set user-stats { user: contributor }
                (merge stats {
                  approved-contributions: (+ (get approved-contributions stats) u1),
                  total-rewards: (+ (get total-rewards stats) contributor-reward),
                  reputation-score: (if (> (+ (get reputation-score stats) u10) u1000) u1000 (+ (get reputation-score stats) u10))
                })
              )
              false
            )
            
            ;; Update validator stats
            (match (map-get? user-stats { user: validator })
              stats
              (map-set user-stats { user: validator }
                (merge stats {
                  total-validations: (+ (get total-validations stats) u1),
                  total-rewards: (+ (get total-rewards stats) validator-fee),
                  reputation-score: (if (> (+ (get reputation-score stats) u5) u1000) u1000 (+ (get reputation-score stats) u5))
                })
              )
              false
            )
          )
        )
        true ;; If rejected, no rewards
      )
    )
    
    (ok score)
  )
)

;; Read-only functions

(define-read-only (get-bounty-info (bounty-id uint))
  (map-get? bounties { bounty-id: bounty-id })
)

(define-read-only (get-contribution-info (contribution-id uint))
  (map-get? contributions { contribution-id: contribution-id })
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

(define-read-only (get-user-bounties (user principal))
  (map-get? user-bounties { user: user })
)

(define-read-only (get-platform-stats)
  {
    total-bounties: (- (var-get next-bounty-id) u1),
    total-contributions: (- (var-get next-contribution-id) u1),
    total-platform-fees: (var-get total-platform-fees)
  }
)

(define-read-only (is-bounty-active (bounty-id uint))
  (match (map-get? bounties { bounty-id: bounty-id })
    bounty
    (and
      (is-eq (get status bounty) STATUS-ACTIVE)
      (not (is-bounty-expired (get deadline bounty)))
    )
    false
  )
)

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

