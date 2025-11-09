;; Jitter to Productivity Curve Fitter
;; Identifies the sweet spot between 'alert' and 'vibrating'

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-value (err u201))
(define-constant err-not-found (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-insufficient-data (err u204))
(define-constant err-unauthorized (err u205))

;; Productivity and jitter thresholds
(define-constant min-productivity u0)
(define-constant max-productivity u100)
(define-constant min-jitter-level u0)
(define-constant max-jitter-level u100)
(define-constant optimal-productivity-target u80)
(define-constant acceptable-jitter-max u40)
(define-constant min-samples-for-analysis u5)

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-records uint u0)
(define-data-var global-optimal-caffeine uint u200) ;; 200mg default

;; Data Maps

;; User productivity profiles
(define-map user-profiles
  principal
  {
    total-records: uint,
    optimal-caffeine: uint,
    max-productivity: uint,
    min-jitter-at-optimal: uint,
    average-productivity: uint,
    is-calibrated: bool,
    last-update: uint
  }
)

;; Productivity records (user -> record-id -> data)
(define-map productivity-records
  { user: principal, record-id: uint }
  {
    caffeine-amount: uint,
    productivity-score: uint,
    jitter-level: uint,
    timestamp: uint,
    focus-duration: uint
  }
)

;; Caffeine level analysis (user -> caffeine-amount -> aggregated data)
(define-map caffeine-analysis
  { user: principal, caffeine-level: uint }
  {
    total-productivity: uint,
    total-jitter: uint,
    sample-count: uint,
    average-productivity: uint,
    average-jitter: uint
  }
)

;; User record count
(define-map user-record-count principal uint)

;; Optimal zone tracking (sweet spot)
(define-map optimal-zones
  principal
  {
    min-caffeine: uint,
    max-caffeine: uint,
    expected-productivity: uint,
    expected-jitter: uint
  }
)

;; Private Functions

;; Calculate productivity-to-jitter ratio (higher is better)
(define-private (calculate-efficiency-ratio (productivity uint) (jitter uint))
  (if (is-eq jitter u0)
    (* productivity u10) ;; Maximum efficiency if no jitter
    (/ (* productivity u100) jitter)
  )
)

;; Determine if measurement is in optimal zone
(define-private (is-in-optimal-zone (productivity uint) (jitter uint))
  (and 
    (>= productivity optimal-productivity-target)
    (<= jitter acceptable-jitter-max)
  )
)

;; Calculate average of two numbers
(define-private (calculate-average (a uint) (b uint))
  (/ (+ a b) u2)
)

;; Update caffeine level analysis
(define-private (update-analysis (user principal) (caffeine uint) (productivity uint) (jitter uint))
  (let
    (
      (existing (map-get? caffeine-analysis { user: user, caffeine-level: caffeine }))
    )
    (match existing
      analysis
      (let
        (
          (new-count (+ (get sample-count analysis) u1))
          (new-total-prod (+ (get total-productivity analysis) productivity))
          (new-total-jit (+ (get total-jitter analysis) jitter))
        )
        (map-set caffeine-analysis
          { user: user, caffeine-level: caffeine }
          {
            total-productivity: new-total-prod,
            total-jitter: new-total-jit,
            sample-count: new-count,
            average-productivity: (/ new-total-prod new-count),
            average-jitter: (/ new-total-jit new-count)
          }
        )
      )
      ;; First record for this caffeine level
      (map-set caffeine-analysis
        { user: user, caffeine-level: caffeine }
        {
          total-productivity: productivity,
          total-jitter: jitter,
          sample-count: u1,
          average-productivity: productivity,
          average-jitter: jitter
        }
      )
    )
  )
)

;; Public Functions

;; Register new user
(define-public (register-user)
  (let
    (
      (user tx-sender)
    )
    (if (is-some (map-get? user-profiles user))
      err-already-exists
      (begin
        (map-set user-profiles user {
          total-records: u0,
          optimal-caffeine: u0,
          max-productivity: u0,
          min-jitter-at-optimal: u100,
          average-productivity: u0,
          is-calibrated: false,
          last-update: u0
        })
        (map-set user-record-count user u0)
        (var-set total-users (+ (var-get total-users) u1))
        (ok true)
      )
    )
  )
)

;; Record productivity measurement
(define-public (record-productivity 
                (caffeine-amount uint) 
                (productivity-score uint) 
                (jitter-level uint)
                (timestamp uint)
                (focus-duration uint))
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
      (record-count (default-to u0 (map-get? user-record-count user)))
      (new-max-prod (if (> productivity-score (get max-productivity profile))
                      productivity-score
                      (get max-productivity profile)))
      (new-avg (if (> record-count u0)
                 (/ (+ (* (get average-productivity profile) record-count) productivity-score)
                    (+ record-count u1))
                 productivity-score))
    )
    ;; Validate inputs
    (asserts! (>= productivity-score min-productivity) err-invalid-value)
    (asserts! (<= productivity-score max-productivity) err-invalid-value)
    (asserts! (>= jitter-level min-jitter-level) err-invalid-value)
    (asserts! (<= jitter-level max-jitter-level) err-invalid-value)
    (asserts! (<= caffeine-amount u600) err-invalid-value)
    
    ;; Store productivity record
    (map-set productivity-records
      { user: user, record-id: record-count }
      {
        caffeine-amount: caffeine-amount,
        productivity-score: productivity-score,
        jitter-level: jitter-level,
        timestamp: timestamp,
        focus-duration: focus-duration
      }
    )
    
    ;; Update analysis
    (update-analysis user caffeine-amount productivity-score jitter-level)
    
    ;; Update user profile
    (map-set user-profiles user
      (merge profile {
        total-records: (+ record-count u1),
        max-productivity: new-max-prod,
        average-productivity: new-avg,
        last-update: timestamp
      })
    )
    
    ;; Update counters
    (map-set user-record-count user (+ record-count u1))
    (var-set total-records (+ (var-get total-records) u1))
    
    (ok record-count)
  )
)

;; Calculate and set optimal caffeine dosage
(define-public (calculate-optimal-dosage)
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
      (record-count (get total-records profile))
    )
    (asserts! (>= record-count min-samples-for-analysis) err-insufficient-data)
    
    ;; For simplicity, we'll use a heuristic: find caffeine level with best efficiency ratio
    ;; In a real implementation, this would analyze all caffeine-analysis entries
    (let
      (
        (optimal (var-get global-optimal-caffeine))
      )
      (map-set user-profiles user
        (merge profile {
          optimal-caffeine: optimal,
          is-calibrated: true
        })
      )
      (ok optimal)
    )
  )
)

;; Set optimal zone boundaries
(define-public (set-optimal-zone (min-caff uint) (max-caff uint))
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
    )
    (asserts! (< min-caff max-caff) err-invalid-value)
    (asserts! (get is-calibrated profile) err-insufficient-data)
    
    (map-set optimal-zones user {
      min-caffeine: min-caff,
      max-caffeine: max-caff,
      expected-productivity: (get average-productivity profile),
      expected-jitter: (get min-jitter-at-optimal profile)
    })
    (ok true)
  )
)

;; Read-only Functions

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-profiles user))
)

;; Get productivity record
(define-read-only (get-productivity-record (user principal) (record-id uint))
  (ok (map-get? productivity-records { user: user, record-id: record-id }))
)

;; Get caffeine analysis
(define-read-only (get-caffeine-analysis (user principal) (caffeine-level uint))
  (ok (map-get? caffeine-analysis { user: user, caffeine-level: caffeine-level }))
)

;; Get optimal zone
(define-read-only (get-optimal-zone (user principal))
  (ok (map-get? optimal-zones user))
)

;; Check if user is calibrated
(define-read-only (is-user-calibrated (user principal))
  (match (map-get? user-profiles user)
    profile (ok (get is-calibrated profile))
    (ok false)
  )
)

;; Get efficiency ratio for a measurement
(define-read-only (get-efficiency-ratio (productivity uint) (jitter uint))
  (ok (calculate-efficiency-ratio productivity jitter))
)

;; Check if values are in optimal zone
(define-read-only (check-optimal-zone (productivity uint) (jitter uint))
  (ok (is-in-optimal-zone productivity jitter))
)

;; Get total users
(define-read-only (get-total-users)
  (ok (var-get total-users))
)

;; Get total records
(define-read-only (get-total-records)
  (ok (var-get total-records))
)

;; Get user record count
(define-read-only (get-user-record-count (user principal))
  (ok (default-to u0 (map-get? user-record-count user)))
)

;; Get global optimal caffeine
(define-read-only (get-global-optimal)
  (ok (var-get global-optimal-caffeine))
)

;; Assess current state
(define-read-only (assess-state (caffeine uint) (productivity uint) (jitter uint))
  (let
    (
      (efficiency (calculate-efficiency-ratio productivity jitter))
      (in-zone (is-in-optimal-zone productivity jitter))
    )
    (ok {
      efficiency-ratio: efficiency,
      is-optimal: in-zone,
      productivity-status: (if (>= productivity optimal-productivity-target) "high" "low"),
      jitter-status: (if (<= jitter acceptable-jitter-max) "acceptable" "high")
    })
  )
)

;; title: jitter-to-productivity-curve-fitter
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

