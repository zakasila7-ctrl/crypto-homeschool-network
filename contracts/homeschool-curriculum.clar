;; Crypto-Powered Homeschooling Curriculum Network
;; A decentralized platform for token-gated educational content subscriptions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-tier (err u104))
(define-constant err-invalid-price (err u105))
(define-constant err-subscription-expired (err u106))
(define-constant err-invalid-rating (err u107))
(define-constant err-insufficient-payment (err u108))
(define-constant err-contract-paused (err u109))
(define-constant err-not-verified (err u110))
(define-constant err-invalid-grade (err u111))
(define-constant err-content-inactive (err u112))

;; Subscription tier durations in blocks (assuming ~10 min per block)
(define-constant monthly-duration u4320)   ;; ~30 days
(define-constant quarterly-duration u12960) ;; ~90 days
(define-constant annual-duration u52560)    ;; ~365 days

;; Platform fee percentage (5%)
(define-constant platform-fee-percentage u5)

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var next-subscription-id uint u1)
(define-data-var next-content-id uint u1)
(define-data-var next-token-id uint u1)
(define-data-var next-review-id uint u1)
(define-data-var platform-revenue uint u0)

;; Subscription tier pricing (in microSTX)
(define-data-var tier-1-price uint u1000000)  ;; 1 STX for monthly
(define-data-var tier-2-price uint u2700000)  ;; 2.7 STX for quarterly (10% discount)
(define-data-var tier-3-price uint u10000000) ;; 10 STX for annual (17% discount)

;; Data Maps

;; Subscription records
(define-map subscriptions
  { subscription-id: uint }
  {
    subscriber: principal,
    tier: uint,
    start-block: uint,
    end-block: uint,
    active: bool
  }
)

;; User's current subscription lookup
(define-map user-subscription
  { user: principal }
  { subscription-id: uint }
)

;; Access tokens
(define-map access-tokens
  { token-id: uint }
  {
    owner: principal,
    subscription-id: uint,
    expiration-block: uint
  }
)

;; Token ownership lookup
(define-map token-by-user
  { user: principal }
  { token-id: uint }
)

;; Curriculum content
(define-map curriculum-content
  { content-id: uint }
  {
    provider: principal,
    subject: (string-ascii 50),
    grade-level: uint,
    tier-requirement: uint,
    price: uint,
    active: bool,
    total-subscribers: uint
  }
)

;; Content access records
(define-map content-access
  { user: principal, content-id: uint }
  { granted: bool, access-count: uint }
)

;; Provider profiles
(define-map providers
  { provider: principal }
  {
    verified: bool,
    content-count: uint,
    total-revenue: uint,
    rating-sum: uint,
    rating-count: uint,
    joined-block: uint
  }
)

;; Content reviews
(define-map reviews
  { review-id: uint }
  {
    content-id: uint,
    reviewer: principal,
    rating: uint,
    review-block: uint
  }
)

;; User reviews lookup
(define-map user-content-review
  { user: principal, content-id: uint }
  { review-id: uint }
)

;; Read-only functions

(define-read-only (get-subscription (subscription-id uint))
  (map-get? subscriptions { subscription-id: subscription-id })
)

(define-read-only (get-user-subscription (user principal))
  (match (map-get? user-subscription { user: user })
    entry (map-get? subscriptions { subscription-id: (get subscription-id entry) })
    none
  )
)

(define-read-only (get-access-token (token-id uint))
  (map-get? access-tokens { token-id: token-id })
)

(define-read-only (get-user-token (user principal))
  (match (map-get? token-by-user { user: user })
    entry (map-get? access-tokens { token-id: (get token-id entry) })
    none
  )
)

(define-read-only (get-content (content-id uint))
  (map-get? curriculum-content { content-id: content-id })
)

(define-read-only (get-provider (provider principal))
  (map-get? providers { provider: provider })
)

(define-read-only (get-review (review-id uint))
  (map-get? reviews { review-id: review-id })
)

(define-read-only (get-tier-price (tier uint))
  (if (is-eq tier u1)
    (ok (var-get tier-1-price))
    (if (is-eq tier u2)
      (ok (var-get tier-2-price))
      (if (is-eq tier u3)
        (ok (var-get tier-3-price))
        err-invalid-tier
      )
    )
  )
)

(define-read-only (check-subscription-active (user principal))
  (match (get-user-subscription user)
    sub (ok (and 
      (get active sub)
      (>= (get end-block sub) burn-block-height)
    ))
    (ok false)
  )
)

(define-read-only (check-content-access (user principal) (content-id uint))
  (match (get-user-subscription user)
    sub
      (match (map-get? curriculum-content { content-id: content-id })
        content
          (ok (and
            (get active sub)
            (>= (get end-block sub) burn-block-height)
            (get active content)
            (>= (get tier sub) (get tier-requirement content))
          ))
        (ok false)
      )
    (ok false)
  )
)

(define-read-only (get-platform-revenue)
  (ok (var-get platform-revenue))
)

(define-read-only (get-provider-rating (provider principal))
  (match (map-get? providers { provider: provider })
    prov
      (if (> (get rating-count prov) u0)
        (ok (/ (get rating-sum prov) (get rating-count prov)))
        (ok u0)
      )
    err-not-found
  )
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

;; Private functions

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount platform-fee-percentage) u100)
)

(define-private (get-tier-duration (tier uint))
  (if (is-eq tier u1)
    monthly-duration
    (if (is-eq tier u2)
      quarterly-duration
      annual-duration
    )
  )
)

;; Public functions

;; Administrative functions

(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok true)
  )
)

(define-public (update-tier-pricing (tier uint) (new-price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-price u0) err-invalid-price)
    (asserts! (and (>= tier u1) (<= tier u3)) err-invalid-tier)
    (if (is-eq tier u1)
      (var-set tier-1-price new-price)
      (if (is-eq tier u2)
        (var-set tier-2-price new-price)
        (var-set tier-3-price new-price)
      )
    )
    (ok true)
  )
)

(define-public (withdraw-platform-revenue (amount uint))
  (let
    (
      (current-revenue (var-get platform-revenue))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount current-revenue) err-insufficient-payment)
    (try! (stx-transfer? amount (as-contract tx-sender) contract-owner))
    (var-set platform-revenue (- current-revenue amount))
    (ok true)
  )
)

;; Provider functions

(define-public (register-provider)
  (let
    (
      (existing-provider (map-get? providers { provider: tx-sender }))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-none existing-provider) err-already-exists)
    (map-set providers
      { provider: tx-sender }
      {
        verified: false,
        content-count: u0,
        total-revenue: u0,
        rating-sum: u0,
        rating-count: u0,
        joined-block: burn-block-height
      }
    )
    (ok true)
  )
)

(define-public (verify-provider (provider principal))
  (let
    (
      (provider-data (unwrap! (map-get? providers { provider: provider }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set providers
      { provider: provider }
      (merge provider-data { verified: true })
    )
    (ok true)
  )
)

(define-public (publish-content (subject (string-ascii 50)) (grade-level uint) (tier-requirement uint) (price uint))
  (let
    (
      (content-id (var-get next-content-id))
      (provider-data (unwrap! (map-get? providers { provider: tx-sender }) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get verified provider-data) err-not-verified)
    (asserts! (and (>= tier-requirement u1) (<= tier-requirement u3)) err-invalid-tier)
    (asserts! (and (>= grade-level u1) (<= grade-level u12)) err-invalid-grade)
    (asserts! (> price u0) err-invalid-price)
    
    (map-set curriculum-content
      { content-id: content-id }
      {
        provider: tx-sender,
        subject: subject,
        grade-level: grade-level,
        tier-requirement: tier-requirement,
        price: price,
        active: true,
        total-subscribers: u0
      }
    )
    
    (map-set providers
      { provider: tx-sender }
      (merge provider-data { content-count: (+ (get content-count provider-data) u1) })
    )
    
    (var-set next-content-id (+ content-id u1))
    (ok content-id)
  )
)

(define-public (toggle-content-status (content-id uint))
  (let
    (
      (content (unwrap! (map-get? curriculum-content { content-id: content-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get provider content)) err-unauthorized)
    (map-set curriculum-content
      { content-id: content-id }
      (merge content { active: (not (get active content)) })
    )
    (ok true)
  )
)

;; Subscription functions

(define-public (subscribe (tier uint))
  (let
    (
      (subscription-id (var-get next-subscription-id))
      (token-id (var-get next-token-id))
      (price (unwrap! (get-tier-price tier) err-invalid-tier))
      (duration (get-tier-duration tier))
      (end-block (+ burn-block-height duration))
      (platform-fee (calculate-platform-fee price))
      (existing-sub (map-get? user-subscription { user: tx-sender }))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (and (>= tier u1) (<= tier u3)) err-invalid-tier)
    
    ;; Transfer payment
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    
    ;; Update platform revenue
    (var-set platform-revenue (+ (var-get platform-revenue) platform-fee))
    
    ;; Create subscription
    (map-set subscriptions
      { subscription-id: subscription-id }
      {
        subscriber: tx-sender,
        tier: tier,
        start-block: burn-block-height,
        end-block: end-block,
        active: true
      }
    )
    
    ;; Link user to subscription
    (map-set user-subscription
      { user: tx-sender }
      { subscription-id: subscription-id }
    )
    
    ;; Mint access token
    (map-set access-tokens
      { token-id: token-id }
      {
        owner: tx-sender,
        subscription-id: subscription-id,
        expiration-block: end-block
      }
    )
    
    ;; Link token to user
    (map-set token-by-user
      { user: tx-sender }
      { token-id: token-id }
    )
    
    (var-set next-subscription-id (+ subscription-id u1))
    (var-set next-token-id (+ token-id u1))
    
    (ok subscription-id)
  )
)

(define-public (renew-subscription (tier uint))
  (let
    (
      (user-sub (unwrap! (map-get? user-subscription { user: tx-sender }) err-not-found))
      (subscription (unwrap! (map-get? subscriptions { subscription-id: (get subscription-id user-sub) }) err-not-found))
      (price (unwrap! (get-tier-price tier) err-invalid-tier))
      (duration (get-tier-duration tier))
      (new-end-block (+ burn-block-height duration))
      (platform-fee (calculate-platform-fee price))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (and (>= tier u1) (<= tier u3)) err-invalid-tier)
    
    ;; Transfer payment
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    
    ;; Update platform revenue
    (var-set platform-revenue (+ (var-get platform-revenue) platform-fee))
    
    ;; Update subscription
    (map-set subscriptions
      { subscription-id: (get subscription-id user-sub) }
      (merge subscription
        {
          tier: tier,
          start-block: burn-block-height,
          end-block: new-end-block,
          active: true
        }
      )
    )
    
    ;; Update access token
    (match (map-get? token-by-user { user: tx-sender })
      token-entry
        (map-set access-tokens
          { token-id: (get token-id token-entry) }
          {
            owner: tx-sender,
            subscription-id: (get subscription-id user-sub),
            expiration-block: new-end-block
          }
        )
      true
    )
    
    (ok (get subscription-id user-sub))
  )
)

(define-public (cancel-subscription)
  (let
    (
      (user-sub (unwrap! (map-get? user-subscription { user: tx-sender }) err-not-found))
      (subscription (unwrap! (map-get? subscriptions { subscription-id: (get subscription-id user-sub) }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get subscriber subscription)) err-unauthorized)
    
    (map-set subscriptions
      { subscription-id: (get subscription-id user-sub) }
      (merge subscription { active: false })
    )
    
    (ok true)
  )
)

;; Content access and review functions

(define-public (access-content (content-id uint))
  (let
    (
      (content (unwrap! (map-get? curriculum-content { content-id: content-id }) err-not-found))
      (has-access (unwrap! (check-content-access tx-sender content-id) err-subscription-expired))
      (existing-access (default-to { granted: false, access-count: u0 } 
        (map-get? content-access { user: tx-sender, content-id: content-id })))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! has-access err-unauthorized)
    (asserts! (get active content) err-content-inactive)
    
    ;; Record access
    (map-set content-access
      { user: tx-sender, content-id: content-id }
      {
        granted: true,
        access-count: (+ (get access-count existing-access) u1)
      }
    )
    
    ;; Update content subscriber count on first access
    (if (not (get granted existing-access))
      (map-set curriculum-content
        { content-id: content-id }
        (merge content { total-subscribers: (+ (get total-subscribers content) u1) })
      )
      true
    )
    
    (ok true)
  )
)

(define-public (submit-review (content-id uint) (rating uint))
  (let
    (
      (review-id (var-get next-review-id))
      (content (unwrap! (map-get? curriculum-content { content-id: content-id }) err-not-found))
      (provider-data (unwrap! (map-get? providers { provider: (get provider content) }) err-not-found))
      (existing-review (map-get? user-content-review { user: tx-sender, content-id: content-id }))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-none existing-review) err-already-exists)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    (asserts! (unwrap! (check-content-access tx-sender content-id) err-unauthorized) err-unauthorized)
    
    ;; Create review
    (map-set reviews
      { review-id: review-id }
      {
        content-id: content-id,
        reviewer: tx-sender,
        rating: rating,
        review-block: burn-block-height
      }
    )
    
    ;; Link review to user and content
    (map-set user-content-review
      { user: tx-sender, content-id: content-id }
      { review-id: review-id }
    )
    
    ;; Update provider rating
    (map-set providers
      { provider: (get provider content) }
      (merge provider-data
        {
          rating-sum: (+ (get rating-sum provider-data) rating),
          rating-count: (+ (get rating-count provider-data) u1)
        }
      )
    )
    
    (var-set next-review-id (+ review-id u1))
    (ok review-id)
  )
)

;; title: homeschool-curriculum
;; version:
;; summary:
;; description:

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

