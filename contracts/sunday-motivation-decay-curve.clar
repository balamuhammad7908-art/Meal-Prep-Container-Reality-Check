;; sunday-motivation-decay-curve.clar
;; Measures enthusiasm drop from grocery store to Wednesday takeout
;; Tracks the exponential decay of meal prep motivation over time

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-motivation (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-time (err u104))

;; Maximum motivation score (100%)
(define-constant MAX-MOTIVATION u100)

;; Decay rate per block (represents time-based enthusiasm drop)
(define-constant DEFAULT-DECAY-RATE u2)

;; Milestones in the motivation decay journey
(define-constant MILESTONE-PREP-COMPLETE u1)
(define-constant MILESTONE-FIRST-SKIP u2)
(define-constant MILESTONE-TAKEOUT-CAPITULATION u3)

;; Data Variables
(define-data-var total-records uint u0)
(define-data-var global-decay-rate uint DEFAULT-DECAY-RATE)

;; Data Maps
;; Main motivation tracking record
(define-map motivation-records
  { user: principal }
  {
    initial-motivation: uint,
    current-motivation: uint,
    start-block: uint,
    last-update-block: uint,
    decay-rate: uint,
    total-meals-prepped: uint,
    total-meals-skipped: uint,
    takeout-count: uint
  }
)

;; Milestone tracking for each user
(define-map user-milestones
  { user: principal, milestone-type: uint }
  {
    achieved: bool,
    block-height: uint,
    motivation-at-milestone: uint
  }
)

;; Historical snapshots for statistical analysis
(define-map motivation-snapshots
  { user: principal, snapshot-id: uint }
  {
    motivation-level: uint,
    block-height: uint,
    days-since-start: uint
  }
)

;; User snapshot counter
(define-map user-snapshot-count
  { user: principal }
  { count: uint }
)

;; Read-only functions

;; Get motivation record for a user
(define-read-only (get-motivation-record (user principal))
  (ok (map-get? motivation-records { user: user }))
)

;; Get milestone achievement
(define-read-only (get-milestone (user principal) (milestone-type uint))
  (ok (map-get? user-milestones { user: user, milestone-type: milestone-type }))
)

;; Calculate current motivation based on decay
(define-read-only (calculate-current-motivation (user principal))
  (let
    (
      (record (unwrap! (map-get? motivation-records { user: user }) err-not-found))
      (blocks-elapsed (- stacks-block-height (get last-update-block record)))
      (decay-amount (* blocks-elapsed (get decay-rate record)))
      (current-motivation (get current-motivation record))
    )
    (ok (if (> decay-amount current-motivation)
      u0
      (- current-motivation decay-amount)
    ))
  )
)

;; Get decay statistics for a user
(define-read-only (get-user-statistics (user principal))
  (match (map-get? motivation-records { user: user })
    record
      (ok {
        initial-motivation: (get initial-motivation record),
        current-motivation: (get current-motivation record),
        blocks-active: (- stacks-block-height (get start-block record)),
        meals-prepped: (get total-meals-prepped record),
        meals-skipped: (get total-meals-skipped record),
        takeout-count: (get takeout-count record),
        decay-rate: (get decay-rate record)
      })
    err-not-found
  )
)

;; Get total number of records
(define-read-only (get-total-records)
  (ok (var-get total-records))
)

;; Get global decay rate
(define-read-only (get-global-decay-rate)
  (ok (var-get global-decay-rate))
)

;; Get snapshot by ID
(define-read-only (get-snapshot (user principal) (snapshot-id uint))
  (ok (map-get? motivation-snapshots { user: user, snapshot-id: snapshot-id }))
)

;; Public functions

;; Record initial motivation (Sunday grocery store enthusiasm)
(define-public (record-motivation (initial-level uint))
  (let
    (
      (user tx-sender)
    )
    ;; Validate motivation level
    (asserts! (<= initial-level MAX-MOTIVATION) err-invalid-motivation)
    (asserts! (is-none (map-get? motivation-records { user: user })) err-already-exists)
    
    ;; Create motivation record
    (map-set motivation-records
      { user: user }
      {
        initial-motivation: initial-level,
        current-motivation: initial-level,
        start-block: stacks-block-height,
        last-update-block: stacks-block-height,
        decay-rate: (var-get global-decay-rate),
        total-meals-prepped: u0,
        total-meals-skipped: u0,
        takeout-count: u0
      }
    )
    
    ;; Initialize snapshot counter
    (map-set user-snapshot-count { user: user } { count: u0 })
    
    ;; Increment total records
    (var-set total-records (+ (var-get total-records) u1))
    
    (ok true)
  )
)

;; Update motivation and record milestone
(define-public (record-milestone (milestone-type uint) (meals-done uint))
  (let
    (
      (user tx-sender)
      (record (unwrap! (map-get? motivation-records { user: user }) err-not-found))
      (current-motivation (unwrap! (calculate-current-motivation user) err-not-found))
    )
    ;; Update the record with current motivation
    (map-set motivation-records
      { user: user }
      (merge record {
        current-motivation: current-motivation,
        last-update-block: stacks-block-height,
        total-meals-prepped: (if (is-eq milestone-type MILESTONE-PREP-COMPLETE)
          (+ (get total-meals-prepped record) meals-done)
          (get total-meals-prepped record)
        ),
        total-meals-skipped: (if (is-eq milestone-type MILESTONE-FIRST-SKIP)
          (+ (get total-meals-skipped record) u1)
          (get total-meals-skipped record)
        ),
        takeout-count: (if (is-eq milestone-type MILESTONE-TAKEOUT-CAPITULATION)
          (+ (get takeout-count record) u1)
          (get takeout-count record)
        )
      })
    )
    
    ;; Record milestone achievement
    (map-set user-milestones
      { user: user, milestone-type: milestone-type }
      {
        achieved: true,
        block-height: stacks-block-height,
        motivation-at-milestone: current-motivation
      }
    )
    
    ;; Create snapshot
    (try! (create-snapshot user current-motivation))
    
    (ok true)
  )
)

;; Create a motivation snapshot for historical analysis
(define-public (create-snapshot (user principal) (motivation-level uint))
  (let
    (
      (snapshot-counter (default-to { count: u0 } (map-get? user-snapshot-count { user: user })))
      (new-snapshot-id (get count snapshot-counter))
      (record (unwrap! (map-get? motivation-records { user: user }) err-not-found))
      (days-elapsed (/ (- stacks-block-height (get start-block record)) u144)) ;; Approximate days
    )
    (map-set motivation-snapshots
      { user: user, snapshot-id: new-snapshot-id }
      {
        motivation-level: motivation-level,
        block-height: stacks-block-height,
        days-since-start: days-elapsed
      }
    )
    
    (map-set user-snapshot-count
      { user: user }
      { count: (+ new-snapshot-id u1) }
    )
    
    (ok new-snapshot-id)
  )
)

;; Manually update motivation (for adjustments)
(define-public (update-current-motivation (new-motivation uint))
  (let
    (
      (user tx-sender)
      (record (unwrap! (map-get? motivation-records { user: user }) err-not-found))
    )
    (asserts! (<= new-motivation MAX-MOTIVATION) err-invalid-motivation)
    
    (map-set motivation-records
      { user: user }
      (merge record {
        current-motivation: new-motivation,
        last-update-block: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Admin function to update global decay rate
(define-public (set-global-decay-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set global-decay-rate new-rate)
    (ok true)
  )
)

;; Reset user's motivation record (fresh start)
(define-public (reset-motivation (new-initial-level uint))
  (let
    (
      (user tx-sender)
    )
    (asserts! (<= new-initial-level MAX-MOTIVATION) err-invalid-motivation)
    (asserts! (is-some (map-get? motivation-records { user: user })) err-not-found)
    
    (map-set motivation-records
      { user: user }
      {
        initial-motivation: new-initial-level,
        current-motivation: new-initial-level,
        start-block: stacks-block-height,
        last-update-block: stacks-block-height,
        decay-rate: (var-get global-decay-rate),
        total-meals-prepped: u0,
        total-meals-skipped: u0,
        takeout-count: u0
      }
    )
    
    (ok true)
  )
)

;; title: sunday-motivation-decay-curve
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

