;; Supplier Loyalty Rewards System
;; A crypto-backed loyalty program for SME suppliers earning tokens for on-time deliveries

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-registered (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-invalid-delivery (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-delivery-not-found (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-invalid-tier (err u108))
(define-constant err-no-rewards-available (err u109))
(define-constant err-invalid-timestamp (err u110))

;; Reward tier multipliers (in basis points, 100 = 1x)
(define-constant bronze-multiplier u60)
(define-constant silver-multiplier u100)
(define-constant gold-multiplier u150)
(define-constant platinum-multiplier u200)

;; Base reward amount per on-time delivery
(define-constant base-reward u100)

;; Performance thresholds (in percentage)
(define-constant bronze-threshold u60)
(define-constant silver-threshold u75)
(define-constant gold-threshold u90)
(define-constant platinum-threshold u95)

;; Data Variables
(define-data-var total-suppliers uint u0)
(define-data-var total-deliveries uint u0)
(define-data-var total-tokens-distributed uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map suppliers
  principal
  {
    business-name: (string-ascii 100),
    registration-block: uint,
    total-deliveries: uint,
    on-time-deliveries: uint,
    token-balance: uint,
    total-earned: uint,
    total-redeemed: uint,
    is-active: bool
  }
)

(define-map deliveries
  { supplier: principal, delivery-id: uint }
  {
    expected-delivery-block: uint,
    actual-delivery-block: uint,
    order-value: uint,
    is-on-time: bool,
    reward-claimed: bool,
    reward-amount: uint,
    logged-at: uint
  }
)

(define-map supplier-delivery-count
  principal
  uint
)

(define-map reward-tiers
  principal
  (string-ascii 20)
)

;; Private Functions

(define-private (calculate-reward-multiplier (performance-rate uint))
  (if (>= performance-rate platinum-threshold)
    platinum-multiplier
    (if (>= performance-rate gold-threshold)
      gold-multiplier
      (if (>= performance-rate silver-threshold)
        silver-multiplier
        (if (>= performance-rate bronze-threshold)
          bronze-multiplier
          u0
        )
      )
    )
  )
)

(define-private (calculate-performance-rate-internal (on-time uint) (total uint))
  (if (is-eq total u0)
    u0
    (/ (* on-time u100) total)
  )
)

(define-private (get-tier-name (performance-rate uint))
  (if (>= performance-rate platinum-threshold)
    "Platinum"
    (if (>= performance-rate gold-threshold)
      "Gold"
      (if (>= performance-rate silver-threshold)
        "Silver"
        (if (>= performance-rate bronze-threshold)
          "Bronze"
          "None"
        )
      )
    )
  )
)

(define-private (calculate-delivery-reward (order-value uint) (multiplier uint))
  (/ (* base-reward multiplier) u100)
)

;; Public Functions

(define-public (register-supplier (business-name (string-ascii 100)))
  (let
    (
      (sender tx-sender)
    )
    (asserts! (not (var-get contract-paused)) (err u111))
    (asserts! (is-none (map-get? suppliers sender)) err-already-registered)
    
    (map-set suppliers sender {
      business-name: business-name,
      registration-block: stacks-block-height,
      total-deliveries: u0,
      on-time-deliveries: u0,
      token-balance: u0,
      total-earned: u0,
      total-redeemed: u0,
      is-active: true
    })
    
    (map-set supplier-delivery-count sender u0)
    (var-set total-suppliers (+ (var-get total-suppliers) u1))
    
    (ok true)
  )
)

(define-public (log-delivery (expected-delivery-block uint) (actual-delivery-block uint) (order-value uint))
  (let
    (
      (sender tx-sender)
      (supplier-data (unwrap! (map-get? suppliers sender) err-not-registered))
      (delivery-count (default-to u0 (map-get? supplier-delivery-count sender)))
      (new-delivery-id (+ delivery-count u1))
      (is-on-time (<= actual-delivery-block expected-delivery-block))
      (new-total-deliveries (+ (get total-deliveries supplier-data) u1))
      (new-on-time-deliveries (if is-on-time 
                                 (+ (get on-time-deliveries supplier-data) u1)
                                 (get on-time-deliveries supplier-data)))
    )
    (asserts! (not (var-get contract-paused)) (err u111))
    (asserts! (> order-value u0) err-invalid-amount)
    (asserts! (> expected-delivery-block u0) err-invalid-timestamp)
    (asserts! (> actual-delivery-block u0) err-invalid-timestamp)
    (asserts! (get is-active supplier-data) err-unauthorized)
    
    (map-set deliveries
      { supplier: sender, delivery-id: new-delivery-id }
      {
        expected-delivery-block: expected-delivery-block,
        actual-delivery-block: actual-delivery-block,
        order-value: order-value,
        is-on-time: is-on-time,
        reward-claimed: false,
        reward-amount: u0,
        logged-at: stacks-block-height
      }
    )
    
    (map-set suppliers sender (merge supplier-data {
      total-deliveries: new-total-deliveries,
      on-time-deliveries: new-on-time-deliveries
    }))
    
    (map-set supplier-delivery-count sender new-delivery-id)
    (var-set total-deliveries (+ (var-get total-deliveries) u1))
    
    (ok new-delivery-id)
  )
)

(define-public (claim-rewards (delivery-id uint))
  (let
    (
      (sender tx-sender)
      (supplier-data (unwrap! (map-get? suppliers sender) err-not-registered))
      (delivery-data (unwrap! (map-get? deliveries { supplier: sender, delivery-id: delivery-id }) err-delivery-not-found))
      (performance-rate (calculate-performance-rate-internal 
                         (get on-time-deliveries supplier-data)
                         (get total-deliveries supplier-data)))
      (multiplier (calculate-reward-multiplier performance-rate))
      (reward-amount (calculate-delivery-reward (get order-value delivery-data) multiplier))
    )
    (asserts! (not (var-get contract-paused)) (err u111))
    (asserts! (get is-active supplier-data) err-unauthorized)
    (asserts! (get is-on-time delivery-data) err-invalid-delivery)
    (asserts! (not (get reward-claimed delivery-data)) (err u112))
    (asserts! (> reward-amount u0) err-no-rewards-available)
    
    (map-set deliveries
      { supplier: sender, delivery-id: delivery-id }
      (merge delivery-data {
        reward-claimed: true,
        reward-amount: reward-amount
      })
    )
    
    (map-set suppliers sender (merge supplier-data {
      token-balance: (+ (get token-balance supplier-data) reward-amount),
      total-earned: (+ (get total-earned supplier-data) reward-amount)
    }))
    
    (map-set reward-tiers sender (get-tier-name performance-rate))
    (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) reward-amount))
    
    (ok reward-amount)
  )
)

(define-public (redeem-tokens (amount uint))
  (let
    (
      (sender tx-sender)
      (supplier-data (unwrap! (map-get? suppliers sender) err-not-registered))
      (current-balance (get token-balance supplier-data))
    )
    (asserts! (not (var-get contract-paused)) (err u111))
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= current-balance amount) err-insufficient-balance)
    (asserts! (get is-active supplier-data) err-unauthorized)
    
    (map-set suppliers sender (merge supplier-data {
      token-balance: (- current-balance amount),
      total-redeemed: (+ (get total-redeemed supplier-data) amount)
    }))
    
    (ok true)
  )
)

(define-public (update-supplier-info (business-name (string-ascii 100)))
  (let
    (
      (sender tx-sender)
      (supplier-data (unwrap! (map-get? suppliers sender) err-not-registered))
    )
    (asserts! (get is-active supplier-data) err-unauthorized)
    
    (map-set suppliers sender (merge supplier-data {
      business-name: business-name
    }))
    
    (ok true)
  )
)

(define-public (deactivate-supplier)
  (let
    (
      (sender tx-sender)
      (supplier-data (unwrap! (map-get? suppliers sender) err-not-registered))
    )
    (map-set suppliers sender (merge supplier-data {
      is-active: false
    }))
    
    (ok true)
  )
)

(define-public (reactivate-supplier)
  (let
    (
      (sender tx-sender)
      (supplier-data (unwrap! (map-get? suppliers sender) err-not-registered))
    )
    (map-set suppliers sender (merge supplier-data {
      is-active: true
    }))
    
    (ok true)
  )
)

;; Admin Functions

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-supplier-info (supplier principal))
  (ok (map-get? suppliers supplier))
)

(define-read-only (get-delivery-record (supplier principal) (delivery-id uint))
  (ok (map-get? deliveries { supplier: supplier, delivery-id: delivery-id }))
)

(define-read-only (calculate-performance-rate (supplier principal))
  (let
    (
      (supplier-data (unwrap! (map-get? suppliers supplier) err-not-registered))
      (on-time (get on-time-deliveries supplier-data))
      (total (get total-deliveries supplier-data))
    )
    (ok (calculate-performance-rate-internal on-time total))
  )
)

(define-read-only (get-reward-tier (supplier principal))
  (let
    (
      (supplier-data (unwrap! (map-get? suppliers supplier) err-not-registered))
      (performance-rate (calculate-performance-rate-internal 
                         (get on-time-deliveries supplier-data)
                         (get total-deliveries supplier-data)))
    )
    (ok (get-tier-name performance-rate))
  )
)

(define-read-only (get-token-balance (supplier principal))
  (let
    (
      (supplier-data (unwrap! (map-get? suppliers supplier) err-not-registered))
    )
    (ok (get token-balance supplier-data))
  )
)

(define-read-only (get-supplier-delivery-count (supplier principal))
  (ok (default-to u0 (map-get? supplier-delivery-count supplier)))
)

(define-read-only (get-total-suppliers)
  (ok (var-get total-suppliers))
)

(define-read-only (get-total-deliveries)
  (ok (var-get total-deliveries))
)

(define-read-only (get-total-tokens-distributed)
  (ok (var-get total-tokens-distributed))
)

(define-read-only (get-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (estimate-reward (supplier principal) (order-value uint))
  (let
    (
      (supplier-data (unwrap! (map-get? suppliers supplier) err-not-registered))
      (performance-rate (calculate-performance-rate-internal 
                         (get on-time-deliveries supplier-data)
                         (get total-deliveries supplier-data)))
      (multiplier (calculate-reward-multiplier performance-rate))
    )
    (ok (calculate-delivery-reward order-value multiplier))
  )
)

(define-read-only (get-tier-multiplier (tier-name (string-ascii 20)))
  (if (is-eq tier-name "Platinum")
    (ok platinum-multiplier)
    (if (is-eq tier-name "Gold")
      (ok gold-multiplier)
      (if (is-eq tier-name "Silver")
        (ok silver-multiplier)
        (if (is-eq tier-name "Bronze")
          (ok bronze-multiplier)
          err-invalid-tier
        )
      )
    )
  )
)

(define-read-only (get-supplier-statistics (supplier principal))
  (let
    (
      (supplier-data (unwrap! (map-get? suppliers supplier) err-not-registered))
      (performance-rate (calculate-performance-rate-internal 
                         (get on-time-deliveries supplier-data)
                         (get total-deliveries supplier-data)))
    )
    (ok {
      total-deliveries: (get total-deliveries supplier-data),
      on-time-deliveries: (get on-time-deliveries supplier-data),
      performance-rate: performance-rate,
      current-tier: (get-tier-name performance-rate),
      token-balance: (get token-balance supplier-data),
      total-earned: (get total-earned supplier-data),
      total-redeemed: (get total-redeemed supplier-data),
      is-active: (get is-active supplier-data)
    })
  )
)

(define-read-only (is-supplier-registered (supplier principal))
  (ok (is-some (map-get? suppliers supplier)))
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: supplier-loyalty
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

