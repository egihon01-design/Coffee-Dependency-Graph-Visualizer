;; Headache Preemptive Strike Calculator
;; Predicts optimal cup timing to avoid withdrawal rage

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-amount (err u101))
(define-constant err-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-time (err u104))
(define-constant err-unauthorized (err u105))

;; Caffeine metabolism constants (in minutes)
(define-constant caffeine-half-life u300) ;; ~5 hours
(define-constant withdrawal-threshold u180) ;; 3 hours
(define-constant recommended-gap u240) ;; 4 hours
(define-constant max-daily-intake u400) ;; 400mg recommended max

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-consumptions uint u0)

;; Data Maps

;; User profile tracking
(define-map user-profiles
  principal
  {
    total-consumption: uint,
    last-cup-time: uint,
    last-cup-amount: uint,
    daily-consumption: uint,
    withdrawal-count: uint,
    optimal-gap: uint,
    is-active: bool
  }
)

;; Consumption history (user -> consumption-id -> details)
(define-map consumption-log
  { user: principal, log-id: uint }
  {
    amount: uint,
    timestamp: uint,
    caffeine-level: uint,
    withdrawal-risk: uint
  }
)

;; User's current consumption count
(define-map user-log-count principal uint)

;; Withdrawal events tracking
(define-map withdrawal-events
  { user: principal, event-id: uint }
  {
    timestamp: uint,
    severity: uint,
    time-since-last-cup: uint
  }
)

;; Private Functions

;; Calculate current caffeine level based on half-life
(define-private (calculate-caffeine-level (amount uint) (time-elapsed uint))
  (let
    (
      (half-lives (/ time-elapsed caffeine-half-life))
      (remaining-factor (- u100 (* half-lives u50)))
    )
    (if (> remaining-factor u0)
      (/ (* amount remaining-factor) u100)
      u0
    )
  )
)

;; Calculate withdrawal risk (0-100)
(define-private (calculate-withdrawal-risk (time-since-last uint) (last-amount uint))
  (if (< time-since-last withdrawal-threshold)
    u0
    (let
      (
        (risk-factor (/ (* (- time-since-last withdrawal-threshold) u100) u60))
        (amount-factor (/ last-amount u10))
      )
      (if (> (+ risk-factor amount-factor) u100)
        u100
        (+ risk-factor amount-factor)
      )
    )
  )
)

;; Determine optimal next cup time
(define-private (calculate-next-cup-time (last-time uint) (last-amount uint))
  (let
    (
      (base-gap (if (> last-amount u200) 
                  (+ recommended-gap u60) 
                  recommended-gap))
    )
    (+ last-time base-gap)
  )
)

;; Public Functions

;; Initialize user profile
(define-public (register-user)
  (let
    (
      (user tx-sender)
    )
    (if (is-some (map-get? user-profiles user))
      err-already-exists
      (begin
        (map-set user-profiles user {
          total-consumption: u0,
          last-cup-time: u0,
          last-cup-amount: u0,
          daily-consumption: u0,
          withdrawal-count: u0,
          optimal-gap: recommended-gap,
          is-active: true
        })
        (map-set user-log-count user u0)
        (var-set total-users (+ (var-get total-users) u1))
        (ok true)
      )
    )
  )
)

;; Log caffeine consumption
(define-public (log-consumption (amount uint) (timestamp uint))
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
      (log-count (default-to u0 (map-get? user-log-count user)))
      (time-elapsed (if (> (get last-cup-time profile) u0)
                      (- timestamp (get last-cup-time profile))
                      u0))
      (current-level (calculate-caffeine-level (get last-cup-amount profile) time-elapsed))
      (withdrawal-risk (calculate-withdrawal-risk time-elapsed (get last-cup-amount profile)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount u500) err-invalid-amount)
    (asserts! (>= timestamp (get last-cup-time profile)) err-invalid-time)
    
    ;; Update consumption log
    (map-set consumption-log
      { user: user, log-id: log-count }
      {
        amount: amount,
        timestamp: timestamp,
        caffeine-level: (+ current-level amount),
        withdrawal-risk: withdrawal-risk
      }
    )
    
    ;; Update user profile
    (map-set user-profiles user
      (merge profile {
        total-consumption: (+ (get total-consumption profile) amount),
        last-cup-time: timestamp,
        last-cup-amount: amount,
        daily-consumption: (+ (get daily-consumption profile) amount)
      })
    )
    
    ;; Update counters
    (map-set user-log-count user (+ log-count u1))
    (var-set total-consumptions (+ (var-get total-consumptions) u1))
    
    (ok log-count)
  )
)

;; Get next recommended cup time
(define-public (get-next-cup-time)
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
    )
    (ok (calculate-next-cup-time (get last-cup-time profile) (get last-cup-amount profile)))
  )
)

;; Record withdrawal event
(define-public (record-withdrawal (timestamp uint) (severity uint))
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
      (time-since-last (- timestamp (get last-cup-time profile)))
      (event-id (get withdrawal-count profile))
    )
    (asserts! (<= severity u10) err-invalid-amount)
    
    (map-set withdrawal-events
      { user: user, event-id: event-id }
      {
        timestamp: timestamp,
        severity: severity,
        time-since-last-cup: time-since-last
      }
    )
    
    (map-set user-profiles user
      (merge profile {
        withdrawal-count: (+ event-id u1)
      })
    )
    
    (ok event-id)
  )
)

;; Read-only Functions

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-profiles user))
)

;; Get consumption history entry
(define-read-only (get-consumption-log (user principal) (log-id uint))
  (ok (map-get? consumption-log { user: user, log-id: log-id }))
)

;; Get current withdrawal risk
(define-read-only (get-withdrawal-risk (user principal) (current-time uint))
  (let
    (
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
      (time-elapsed (- current-time (get last-cup-time profile)))
    )
    (ok (calculate-withdrawal-risk time-elapsed (get last-cup-amount profile)))
  )
)

;; Get withdrawal event
(define-read-only (get-withdrawal-event (user principal) (event-id uint))
  (ok (map-get? withdrawal-events { user: user, event-id: event-id }))
)

;; Get total users
(define-read-only (get-total-users)
  (ok (var-get total-users))
)

;; Get total consumptions
(define-read-only (get-total-consumptions)
  (ok (var-get total-consumptions))
)

;; Get user log count
(define-read-only (get-user-log-count (user principal))
  (ok (default-to u0 (map-get? user-log-count user)))
)

;; Check if over daily limit
(define-read-only (is-over-daily-limit (user principal))
  (let
    (
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
    )
    (ok (>= (get daily-consumption profile) max-daily-intake))
  )
)

;; Reset daily consumption (to be called by user at start of new day)
(define-public (reset-daily-consumption)
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
    )
    (map-set user-profiles user
      (merge profile { daily-consumption: u0 })
    )
    (ok true)
  )
)

;; title: headache-preemptive-strike-calculator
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

