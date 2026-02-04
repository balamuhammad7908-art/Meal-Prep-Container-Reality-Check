;; container-amnesia-detection.clar
;; Alerts when fridge archaeology reveals forgotten protein sources
;; Tracks meal prep containers and their freshness status

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-container (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-not-authorized (err u204))

;; Freshness thresholds (in blocks, approximately)
;; 1 block ~= 10 minutes, so 144 blocks ~= 1 day
(define-constant FRESH-THRESHOLD u288)      ;; 2 days
(define-constant WARNING-THRESHOLD u576)    ;; 4 days
(define-constant DANGER-THRESHOLD u1008)    ;; 7 days
(define-constant HAZMAT-THRESHOLD u2016)    ;; 14 days

;; Alert status levels
(define-constant STATUS-FRESH u1)
(define-constant STATUS-WARNING u2)
(define-constant STATUS-DANGER u3)
(define-constant STATUS-HAZMAT u4)
(define-constant STATUS-ARCHAEOLOGICAL u5)

;; Data Variables
(define-data-var total-containers uint u0)
(define-data-var total-alerts-sent uint u0)
(define-data-var total-archaeological-discoveries uint u0)

;; Data Maps

;; Main container tracking
(define-map containers
  { container-id: uint }
  {
    owner: principal,
    contents-description: (string-ascii 256),
    creation-block: uint,
    last-inspection-block: uint,
    inspection-count: uint,
    alert-status: uint,
    is-active: bool
  }
)

;; User's container registry
(define-map user-containers
  { owner: principal, index: uint }
  { container-id: uint }
)

;; User container count
(define-map user-container-count
  { owner: principal }
  { count: uint }
)

;; Alert history for containers
(define-map container-alerts
  { container-id: uint, alert-id: uint }
  {
    alert-type: uint,
    triggered-block: uint,
    age-at-alert: uint
  }
)

;; Alert counter per container
(define-map container-alert-count
  { container-id: uint }
  { count: uint }
)

;; Archaeological discoveries (containers of unknown age)
(define-map archaeological-finds
  { find-id: uint }
  {
    discoverer: principal,
    description: (string-ascii 256),
    discovery-block: uint,
    estimated-age: uint,
    condition: (string-ascii 64)
  }
)

;; Read-only functions

;; Get container details
(define-read-only (get-container (container-id uint))
  (ok (map-get? containers { container-id: container-id }))
)

;; Get container by user and index
(define-read-only (get-user-container (owner principal) (index uint))
  (match (map-get? user-containers { owner: owner, index: index })
    entry (get-container (get container-id entry))
    err-not-found
  )
)

;; Get user's total container count
(define-read-only (get-user-container-count (owner principal))
  (ok (default-to { count: u0 } (map-get? user-container-count { owner: owner })))
)

;; Calculate container age in blocks
(define-read-only (get-container-age (container-id uint))
  (match (map-get? containers { container-id: container-id })
    container
      (ok (- stacks-block-height (get creation-block container)))
    err-not-found
  )
)

;; Check freshness status based on age
(define-read-only (check-freshness-status (container-id uint))
  (let
    (
      (age (unwrap! (get-container-age container-id) err-not-found))
    )
    (ok
      (if (<= age FRESH-THRESHOLD)
        STATUS-FRESH
        (if (<= age WARNING-THRESHOLD)
          STATUS-WARNING
          (if (<= age DANGER-THRESHOLD)
            STATUS-DANGER
            (if (<= age HAZMAT-THRESHOLD)
              STATUS-HAZMAT
              STATUS-ARCHAEOLOGICAL
            )
          )
        )
      )
    )
  )
)

;; Get alert history for a container
(define-read-only (get-container-alert (container-id uint) (alert-id uint))
  (ok (map-get? container-alerts { container-id: container-id, alert-id: alert-id }))
)

;; Get total statistics
(define-read-only (get-statistics)
  (ok {
    total-containers: (var-get total-containers),
    total-alerts: (var-get total-alerts-sent),
    archaeological-finds: (var-get total-archaeological-discoveries)
  })
)

;; Get archaeological discovery details
(define-read-only (get-archaeological-find (find-id uint))
  (ok (map-get? archaeological-finds { find-id: find-id }))
)

;; Public functions

;; Register a new container
(define-public (register-container (contents (string-ascii 256)))
  (let
    (
      (new-container-id (+ (var-get total-containers) u1))
      (user tx-sender)
      (user-count (get count (default-to { count: u0 } (map-get? user-container-count { owner: user }))))
    )
    ;; Create container record
    (map-set containers
      { container-id: new-container-id }
      {
        owner: user,
        contents-description: contents,
        creation-block: stacks-block-height,
        last-inspection-block: stacks-block-height,
        inspection-count: u0,
        alert-status: STATUS-FRESH,
        is-active: true
      }
    )
    
    ;; Add to user's container list
    (map-set user-containers
      { owner: user, index: user-count }
      { container-id: new-container-id }
    )
    
    ;; Update user container count
    (map-set user-container-count
      { owner: user }
      { count: (+ user-count u1) }
    )
    
    ;; Initialize alert counter
    (map-set container-alert-count
      { container-id: new-container-id }
      { count: u0 }
    )
    
    ;; Increment total
    (var-set total-containers new-container-id)
    
    (ok new-container-id)
  )
)

;; Update inspection timestamp
(define-public (record-inspection (container-id uint))
  (let
    (
      (container (unwrap! (map-get? containers { container-id: container-id }) err-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq tx-sender (get owner container)) err-not-authorized)
    (asserts! (get is-active container) err-invalid-container)
    
    ;; Update inspection data
    (map-set containers
      { container-id: container-id }
      (merge container {
        last-inspection-block: stacks-block-height,
        inspection-count: (+ (get inspection-count container) u1)
      })
    )
    
    (ok true)
  )
)

;; Check and update alert status
(define-public (update-alert-status (container-id uint))
  (let
    (
      (container (unwrap! (map-get? containers { container-id: container-id }) err-not-found))
      (current-status (unwrap! (check-freshness-status container-id) err-not-found))
      (old-status (get alert-status container))
    )
    ;; Only update if status has changed and worsened
    (if (and (> current-status old-status) (get is-active container))
      (begin
        ;; Update container status
        (map-set containers
          { container-id: container-id }
          (merge container { alert-status: current-status })
        )
        
        ;; Create alert record
        (try! (create-alert container-id current-status))
        
        (ok true)
      )
      (ok false)
    )
  )
)

;; Create an alert record
(define-public (create-alert (container-id uint) (alert-type uint))
  (let
    (
      (alert-counter (default-to { count: u0 } (map-get? container-alert-count { container-id: container-id })))
      (new-alert-id (get count alert-counter))
      (age (unwrap! (get-container-age container-id) err-not-found))
    )
    (map-set container-alerts
      { container-id: container-id, alert-id: new-alert-id }
      {
        alert-type: alert-type,
        triggered-block: stacks-block-height,
        age-at-alert: age
      }
    )
    
    (map-set container-alert-count
      { container-id: container-id }
      { count: (+ new-alert-id u1) }
    )
    
    (var-set total-alerts-sent (+ (var-get total-alerts-sent) u1))
    
    (ok new-alert-id)
  )
)

;; Mark container as consumed/removed
(define-public (deactivate-container (container-id uint))
  (let
    (
      (container (unwrap! (map-get? containers { container-id: container-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner container)) err-not-authorized)
    
    (map-set containers
      { container-id: container-id }
      (merge container { is-active: false })
    )
    
    (ok true)
  )
)

;; Report an archaeological discovery
(define-public (report-archaeological-find 
    (description (string-ascii 256)) 
    (estimated-age uint)
    (condition (string-ascii 64))
  )
  (let
    (
      (find-id (+ (var-get total-archaeological-discoveries) u1))
    )
    (map-set archaeological-finds
      { find-id: find-id }
      {
        discoverer: tx-sender,
        description: description,
        discovery-block: stacks-block-height,
        estimated-age: estimated-age,
        condition: condition
      }
    )
    
    (var-set total-archaeological-discoveries find-id)
    
    (ok find-id)
  )
)

;; Batch update alerts for multiple containers
(define-public (batch-update-alerts (container-ids (list 10 uint)))
  (begin
    (map update-alert-status container-ids)
    (ok true)
  )
)

;; Update container description
(define-public (update-container-description (container-id uint) (new-description (string-ascii 256)))
  (let
    (
      (container (unwrap! (map-get? containers { container-id: container-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner container)) err-not-authorized)
    
    (map-set containers
      { container-id: container-id }
      (merge container { contents-description: new-description })
    )
    
    (ok true)
  )
)

;; title: container-amnesia-detection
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

