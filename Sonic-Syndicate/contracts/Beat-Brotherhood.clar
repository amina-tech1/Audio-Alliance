;; Independent Music Producer Cooperative Smart Contract
;; A decentralized platform for managing collaborative music production,
;; handling artist memberships, album funding, royalty distribution, and equipment sharing

;; Access control and validation error constants
(define-constant ERR-ACCESS-RESTRICTED (err u1))
(define-constant ERR-ARTIST-NOT-FOUND (err u2))
(define-constant ERR-ARTIST-ALREADY-REGISTERED (err u3))
(define-constant ERR-INSUFFICIENT-BALANCE (err u4))
(define-constant ERR-INVALID-AMOUNT-VALUE (err u5))
(define-constant ERR-ALBUM-NOT-FOUND (err u6))
(define-constant ERR-ALBUM-ALREADY-EXISTS (err u7))
(define-constant ERR-ALBUM-NOT-IN-PRODUCTION (err u8))
(define-constant ERR-INVALID-EQUITY-PERCENTAGE (err u9))
(define-constant ERR-PAYOUT-NOT-AVAILABLE (err u10))
(define-constant ERR-VOTING-DEADLINE-PASSED (err u11))
(define-constant ERR-DUPLICATE-VOTE (err u12))
(define-constant ERR-MINIMUM-ARTISTS-REQUIRED (err u13))
(define-constant ERR-INVALID-PARAMETER (err u14))
(define-constant ERR-STRING-LENGTH-INVALID (err u15))

;; Cooperative governance and operational constants
(define-constant cooperative-founder tx-sender)
(define-constant minimum-artist-count u3)
(define-constant maximum-single-artist-equity u40)
(define-constant motion-voting-period u1008)
(define-constant maximum-album-production-time u52560)

;; Artist member data structure with comprehensive tracking
(define-map music-artist-registry
  principal
  {
    equity-stake-points: uint,
    total-investment-contributed: uint,
    join-date-block: uint,
    active-membership-flag: bool
  }
)

;; Album production project management structure
(define-map album-production-registry
  uint
  {
    album-title: (string-ascii 50),
    album-description: (string-ascii 200),
    production-budget-needed: uint,
    funds-raised-current: uint,
    projected-royalty-earnings: uint,
    production-status: (string-ascii 20),
    started-at-block: uint,
    deadline-block-height: uint,
    lead-producer: principal
  }
)

;; Royalty tracking and distribution management
(define-map album-royalty-accounts
  uint
  {
    total-royalties-earned: uint,
    royalties-distributed-total: uint,
    last-distribution-block: uint
  }
)

;; Individual artist investment per album tracking
(define-map artist-album-investments
  { album-project-id: uint, investor-artist: principal }
  {
    amount-invested: uint,
    investment-block: uint
  }
)

;; Democratic governance motion system
(define-map cooperative-governance-motions
  uint
  {
    motion-proposer: principal,
    motion-title: (string-ascii 100),
    motion-description: (string-ascii 300),
    motion-type: (string-ascii 30),
    motion-target-artist: (optional principal),
    motion-amount: (optional uint),
    votes-in-favor: uint,
    votes-against: uint,
    voting-ends-at-block: uint,
    motion-executed: bool
  }
)

;; Artist voting participation tracking
(define-map artist-vote-history
  { motion-id: uint, voting-artist: principal }
  { voted: bool, vote-choice: (string-ascii 10) }
)

;; Global state management variables
(define-data-var next-album-id-counter uint u1)
(define-data-var next-motion-id-counter uint u1)
(define-data-var total-active-artists uint u0)
(define-data-var total-equity-points-issued uint u0)
(define-data-var cooperative-treasury uint u0)

;; String validation utility functions
(define-private (check-string-length (text (string-ascii 300)) (min-length uint) (max-length uint))
  (let ((text-len (len text)))
    (and (>= text-len min-length) (<= text-len max-length))
  )
)

(define-private (validate-album-title (title (string-ascii 50)))
  (check-string-length title u1 u50)
)

(define-private (validate-album-description (description (string-ascii 200)))
  (check-string-length description u1 u200)
)

(define-private (validate-motion-title (title (string-ascii 100)))
  (check-string-length title u1 u100)
)

(define-private (validate-motion-description (description (string-ascii 300)))
  (check-string-length description u1 u300)
)

(define-private (validate-motion-type (motion-type (string-ascii 30)))
  (or (is-eq motion-type "ADD_MEMBER")
      (is-eq motion-type "REMOVE_MEMBER")
      (is-eq motion-type "FUND_ALLOCATION")
      (is-eq motion-type "POLICY_CHANGE")
      (is-eq motion-type "OTHER"))
)

(define-private (validate-target-artist-requirement (motion-type (string-ascii 30)) (target (optional principal)))
  (if (or (is-eq motion-type "ADD_MEMBER") (is-eq motion-type "REMOVE_MEMBER"))
    (is-some target)
    true
  )
)

(define-private (validate-amount-requirement (motion-type (string-ascii 30)) (amount (optional uint)))
  (if (is-eq motion-type "FUND_ALLOCATION")
    (match amount
      some-val (> some-val u0)
      false
    )
    true
  )
)

;; Artist membership management functions
(define-public (register-artist-member (new-artist principal) (initial-equity-points uint))
  (let (
    (existing-artist (map-get? music-artist-registry new-artist))
    (current-equity-total (var-get total-equity-points-issued))
    (new-equity-total (+ current-equity-total initial-equity-points))
    (equity-percentage (/ (* initial-equity-points u100) new-equity-total))
  )
    (asserts! (is-none existing-artist) ERR-ARTIST-ALREADY-REGISTERED)
    (asserts! (<= equity-percentage maximum-single-artist-equity) ERR-INVALID-EQUITY-PERCENTAGE)
    (asserts! (> initial-equity-points u0) ERR-INVALID-AMOUNT-VALUE)
    
    (map-set music-artist-registry new-artist {
      equity-stake-points: initial-equity-points,
      total-investment-contributed: u0,
      join-date-block: block-height,
      active-membership-flag: true
    })
    
    (var-set total-active-artists (+ (var-get total-active-artists) u1))
    (var-set total-equity-points-issued new-equity-total)
    
    (ok true)
  )
)

(define-public (remove-artist-member (target-artist principal))
  (let (
    (artist-data (unwrap! (map-get? music-artist-registry target-artist) ERR-ARTIST-NOT-FOUND))
    (artist-equity (get equity-stake-points artist-data))
    (current-artist-count (var-get total-active-artists))
    (current-equity-total (var-get total-equity-points-issued))
  )
    (asserts! (is-eq tx-sender cooperative-founder) ERR-ACCESS-RESTRICTED)
    (asserts! (get active-membership-flag artist-data) ERR-ARTIST-NOT-FOUND)
    (asserts! (> current-artist-count minimum-artist-count) ERR-MINIMUM-ARTISTS-REQUIRED)
    (asserts! (>= current-equity-total artist-equity) ERR-INVALID-AMOUNT-VALUE)
    
    (map-set music-artist-registry target-artist 
      {
        equity-stake-points: (get equity-stake-points artist-data),
        total-investment-contributed: (get total-investment-contributed artist-data),
        join-date-block: (get join-date-block artist-data),
        active-membership-flag: false
      }
    )
    
    (var-set total-active-artists (- current-artist-count u1))
    (var-set total-equity-points-issued (- current-equity-total artist-equity))
    
    (ok true)
  )
)

;; Album production project creation and funding
(define-public (create-album-project 
  (album-title (string-ascii 50))
  (album-description (string-ascii 200))
  (production-budget uint)
  (projected-royalties uint)
  (production-timeline-blocks uint)
)
  (let (
    (album-id (var-get next-album-id-counter))
    (creator-data (unwrap! (map-get? music-artist-registry tx-sender) ERR-ARTIST-NOT-FOUND))
    (validated-title album-title)
    (validated-description album-description)
    (validated-timeline production-timeline-blocks)
    (validated-royalties projected-royalties)
  )
    (asserts! (get active-membership-flag creator-data) ERR-ACCESS-RESTRICTED)
    (asserts! (validate-album-title validated-title) ERR-STRING-LENGTH-INVALID)
    (asserts! (validate-album-description validated-description) ERR-STRING-LENGTH-INVALID)
    (asserts! (> production-budget u0) ERR-INVALID-AMOUNT-VALUE)
    (asserts! (>= validated-royalties u0) ERR-INVALID-AMOUNT-VALUE)
    (asserts! (and (> validated-timeline u0) (<= validated-timeline maximum-album-production-time)) ERR-INVALID-PARAMETER)
    (asserts! (<= validated-timeline (- u340282366920938463463374607431768211455 block-height)) ERR-INVALID-PARAMETER)
    
    (map-set album-production-registry album-id {
      album-title: validated-title,
      album-description: validated-description,
      production-budget-needed: production-budget,
      funds-raised-current: u0,
      projected-royalty-earnings: validated-royalties,
      production-status: "FUNDING",
      started-at-block: block-height,
      deadline-block-height: (+ block-height validated-timeline),
      lead-producer: tx-sender
    })
    
    (map-set album-royalty-accounts album-id {
      total-royalties-earned: u0,
      royalties-distributed-total: u0,
      last-distribution-block: u0
    })
    
    (var-set next-album-id-counter (+ album-id u1))
    
    (ok album-id)
  )
)

(define-public (fund-album-production (album-id uint) (funding-amount uint))
  (let (
    (album-data (unwrap! (map-get? album-production-registry album-id) ERR-ALBUM-NOT-FOUND))
    (artist-data (unwrap! (map-get? music-artist-registry tx-sender) ERR-ARTIST-NOT-FOUND))
    (current-funds (get funds-raised-current album-data))
    (budget-needed (get production-budget-needed album-data))
    (new-funds-total (+ current-funds funding-amount))
    (treasury-balance (var-get cooperative-treasury))
    (artist-contributions (get total-investment-contributed artist-data))
  )
    (asserts! (get active-membership-flag artist-data) ERR-ACCESS-RESTRICTED)
    (asserts! (is-eq (get production-status album-data) "FUNDING") ERR-ALBUM-NOT-IN-PRODUCTION)
    (asserts! (> funding-amount u0) ERR-INVALID-AMOUNT-VALUE)
    (asserts! (<= new-funds-total budget-needed) ERR-INVALID-AMOUNT-VALUE)
    (asserts! (<= funding-amount (- u340282366920938463463374607431768211455 treasury-balance)) ERR-INVALID-AMOUNT-VALUE)
    (asserts! (<= funding-amount (- u340282366920938463463374607431768211455 artist-contributions)) ERR-INVALID-AMOUNT-VALUE)
    
    (map-set artist-album-investments 
      { album-project-id: album-id, investor-artist: tx-sender }
      {
        amount-invested: funding-amount,
        investment-block: block-height
      }
    )
    
    (map-set album-production-registry album-id 
      {
        album-title: (get album-title album-data),
        album-description: (get album-description album-data),
        production-budget-needed: (get production-budget-needed album-data),
        funds-raised-current: new-funds-total,
        projected-royalty-earnings: (get projected-royalty-earnings album-data),
        production-status: (if (is-eq new-funds-total budget-needed) "ACTIVE" "FUNDING"),
        started-at-block: (get started-at-block album-data),
        deadline-block-height: (get deadline-block-height album-data),
        lead-producer: (get lead-producer album-data)
      }
    )
    
    (map-set music-artist-registry tx-sender 
      {
        equity-stake-points: (get equity-stake-points artist-data),
        total-investment-contributed: (+ artist-contributions funding-amount),
        join-date-block: (get join-date-block artist-data),
        active-membership-flag: (get active-membership-flag artist-data)
      }
    )
    
    (var-set cooperative-treasury (+ treasury-balance funding-amount))
    
    (ok true)
  )
)

(define-public (record-album-royalties (album-id uint) (royalty-amount uint))
  (let (
    (album-data (unwrap! (map-get? album-production-registry album-id) ERR-ALBUM-NOT-FOUND))
    (royalty-data (unwrap! (map-get? album-royalty-accounts album-id) ERR-ALBUM-NOT-FOUND))
    (treasury-balance (var-get cooperative-treasury))
    (current-royalties (get total-royalties-earned royalty-data))
  )
    (asserts! (is-eq tx-sender (get lead-producer album-data)) ERR-ACCESS-RESTRICTED)
    (asserts! (is-eq (get production-status album-data) "ACTIVE") ERR-ALBUM-NOT-IN-PRODUCTION)
    (asserts! (> royalty-amount u0) ERR-INVALID-AMOUNT-VALUE)
    (asserts! (<= royalty-amount (- u340282366920938463463374607431768211455 treasury-balance)) ERR-INVALID-AMOUNT-VALUE)
    (asserts! (<= royalty-amount (- u340282366920938463463374607431768211455 current-royalties)) ERR-INVALID-AMOUNT-VALUE)
    
    (map-set album-royalty-accounts album-id 
      {
        total-royalties-earned: (+ current-royalties royalty-amount),
        royalties-distributed-total: (get royalties-distributed-total royalty-data),
        last-distribution-block: (get last-distribution-block royalty-data)
      }
    )
    
    (var-set cooperative-treasury (+ treasury-balance royalty-amount))
    
    (ok true)
  )
)

;; Royalty distribution system
(define-public (distribute-album-royalties (album-id uint))
  (let (
    (album-data (unwrap! (map-get? album-production-registry album-id) ERR-ALBUM-NOT-FOUND))
    (royalty-data (unwrap! (map-get? album-royalty-accounts album-id) ERR-ALBUM-NOT-FOUND))
    (total-earned (get total-royalties-earned royalty-data))
    (already-distributed (get royalties-distributed-total royalty-data))
    (available-for-distribution (- total-earned already-distributed))
  )
    (asserts! (is-eq tx-sender (get lead-producer album-data)) ERR-ACCESS-RESTRICTED)
    (asserts! (> available-for-distribution u0) ERR-INSUFFICIENT-BALANCE)
    
    (map-set album-royalty-accounts album-id 
      {
        total-royalties-earned: (get total-royalties-earned royalty-data),
        royalties-distributed-total: total-earned,
        last-distribution-block: block-height
      }
    )
    
    (ok available-for-distribution)
  )
)

(define-read-only (calculate-artist-royalty-share (album-id uint) (artist-principal principal))
  (let (
    (album-data (map-get? album-production-registry album-id))
    (investment-data (map-get? artist-album-investments { album-project-id: album-id, investor-artist: artist-principal }))
  )
    (match album-data
      album (match investment-data
        investment (let (
          (artist-investment (get amount-invested investment))
          (total-funding (get funds-raised-current album))
        )
          (if (> total-funding u0)
            (some (/ (* artist-investment u100) total-funding))
            none
          )
        )
        none
      )
      none
    )
  )
)

;; Democratic governance system
(define-public (submit-governance-motion 
  (motion-title (string-ascii 100))
  (motion-description (string-ascii 300))
  (motion-type (string-ascii 30))
  (target-artist (optional principal))
  (motion-amount (optional uint))
)
  (let (
    (motion-id (var-get next-motion-id-counter))
    (proposer-data (unwrap! (map-get? music-artist-registry tx-sender) ERR-ARTIST-NOT-FOUND))
    (validated-title motion-title)
    (validated-description motion-description)
    (validated-type motion-type)
  )
    (asserts! (get active-membership-flag proposer-data) ERR-ACCESS-RESTRICTED)
    (asserts! (validate-motion-title validated-title) ERR-STRING-LENGTH-INVALID)
    (asserts! (validate-motion-description validated-description) ERR-STRING-LENGTH-INVALID)
    (asserts! (validate-motion-type validated-type) ERR-INVALID-PARAMETER)
    (asserts! (validate-target-artist-requirement validated-type target-artist) ERR-INVALID-PARAMETER)
    (asserts! (validate-amount-requirement validated-type motion-amount) ERR-INVALID-AMOUNT-VALUE)
    (asserts! (<= motion-voting-period (- u340282366920938463463374607431768211455 block-height)) ERR-INVALID-PARAMETER)
    
    (map-set cooperative-governance-motions motion-id {
      motion-proposer: tx-sender,
      motion-title: validated-title,
      motion-description: validated-description,
      motion-type: validated-type,
      motion-target-artist: target-artist,
      motion-amount: motion-amount,
      votes-in-favor: u0,
      votes-against: u0,
      voting-ends-at-block: (+ block-height motion-voting-period),
      motion-executed: false
    })
    
    (var-set next-motion-id-counter (+ motion-id u1))
    
    (ok motion-id)
  )
)

(define-public (cast-motion-vote (motion-id uint) (vote-in-favor bool))
  (let (
    (motion-data (unwrap! (map-get? cooperative-governance-motions motion-id) ERR-ALBUM-NOT-FOUND))
    (voter-data (unwrap! (map-get? music-artist-registry tx-sender) ERR-ARTIST-NOT-FOUND))
    (existing-vote (map-get? artist-vote-history { motion-id: motion-id, voting-artist: tx-sender }))
    (voter-equity (get equity-stake-points voter-data))
    (current-favor-votes (get votes-in-favor motion-data))
    (current-against-votes (get votes-against motion-data))
  )
    (asserts! (get active-membership-flag voter-data) ERR-ACCESS-RESTRICTED)
    (asserts! (< block-height (get voting-ends-at-block motion-data)) ERR-VOTING-DEADLINE-PASSED)
    (asserts! (is-none existing-vote) ERR-DUPLICATE-VOTE)
    (asserts! (> voter-equity u0) ERR-INVALID-AMOUNT-VALUE)
    
    (if vote-in-favor
      (asserts! (<= voter-equity (- u340282366920938463463374607431768211455 current-favor-votes)) ERR-INVALID-AMOUNT-VALUE)
      (asserts! (<= voter-equity (- u340282366920938463463374607431768211455 current-against-votes)) ERR-INVALID-AMOUNT-VALUE)
    )
    
    (map-set artist-vote-history 
      { motion-id: motion-id, voting-artist: tx-sender }
      { voted: true, vote-choice: (if vote-in-favor "FOR" "AGAINST") }
    )
    
    (map-set cooperative-governance-motions motion-id 
      {
        motion-proposer: (get motion-proposer motion-data),
        motion-title: (get motion-title motion-data),
        motion-description: (get motion-description motion-data),
        motion-type: (get motion-type motion-data),
        motion-target-artist: (get motion-target-artist motion-data),
        motion-amount: (get motion-amount motion-data),
        votes-in-favor: (if vote-in-favor 
          (+ current-favor-votes voter-equity)
          current-favor-votes
        ),
        votes-against: (if vote-in-favor 
          current-against-votes
          (+ current-against-votes voter-equity)
        ),
        voting-ends-at-block: (get voting-ends-at-block motion-data),
        motion-executed: (get motion-executed motion-data)
      }
    )
    
    (ok true)
  )
)

;; Data retrieval functions
(define-read-only (get-artist-profile (artist-principal principal))
  (map-get? music-artist-registry artist-principal)
)

(define-read-only (get-album-details (album-id uint))
  (map-get? album-production-registry album-id)
)

(define-read-only (get-album-royalty-summary (album-id uint))
  (map-get? album-royalty-accounts album-id)
)

(define-read-only (get-artist-investment-details (album-id uint) (artist-principal principal))
  (map-get? artist-album-investments { album-project-id: album-id, investor-artist: artist-principal })
)

(define-read-only (get-motion-details (motion-id uint))
  (map-get? cooperative-governance-motions motion-id)
)

(define-read-only (get-cooperative-statistics)
  {
    total-artists: (var-get total-active-artists),
    total-equity-points: (var-get total-equity-points-issued),
    treasury-balance: (var-get cooperative-treasury),
    next-album-id: (var-get next-album-id-counter),
    next-motion-id: (var-get next-motion-id-counter)
  }
)

(define-read-only (check-artist-voting-eligibility (artist-principal principal))
  (match (map-get? music-artist-registry artist-principal)
    artist-data (get active-membership-flag artist-data)
    false
  )
)

(define-read-only (calculate-total-motion-votes (motion-id uint))
  (match (map-get? cooperative-governance-motions motion-id)
    motion-data (+ (get votes-in-favor motion-data) (get votes-against motion-data))
    u0
  )
)