;; Goal Decomposition Pipeline Contract
;; Converts monolithic life goals into maintainable micro-aspirations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-input (err u105))
(define-constant err-goal-completed (err u106))
(define-constant err-invalid-deadline (err u107))

;; Status constants
(define-constant status-active u1)
(define-constant status-in-progress u2)
(define-constant status-completed u3)
(define-constant status-abandoned u4)
(define-constant status-pending u5)

;; Priority constants
(define-constant priority-low u1)
(define-constant priority-medium u2)
(define-constant priority-high u3)

;; Data Variables
(define-data-var next-goal-id uint u1)
(define-data-var next-micro-id uint u1)
(define-data-var total-goals-created uint u0)
(define-data-var total-goals-completed uint u0)

;; Data Maps
(define-map goals
  { goal-id: uint }
  {
    owner: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    status: uint,
    created-at: uint,
    deadline: uint,
    total-micros: uint,
    completed-micros: uint,
    priority: uint
  }
)

(define-map micro-aspirations
  { micro-id: uint }
  {
    parent-goal-id: uint,
    owner: principal,
    title: (string-ascii 200),
    week-number: uint,
    status: uint,
    priority: uint,
    created-at: uint,
    completed-at: (optional uint)
  }
)

(define-map user-goals
  { user: principal, goal-id: uint }
  { exists: bool }
)

(define-map goal-micro-mapping
  { goal-id: uint, micro-id: uint }
  { exists: bool }
)

;; Read-only functions
(define-read-only (get-goal (goal-id uint))
  (map-get? goals { goal-id: goal-id })
)

(define-read-only (get-micro-aspiration (micro-id uint))
  (map-get? micro-aspirations { micro-id: micro-id })
)

(define-read-only (get-next-goal-id)
  (ok (var-get next-goal-id))
)

(define-read-only (get-next-micro-id)
  (ok (var-get next-micro-id))
)

(define-read-only (get-total-goals-created)
  (ok (var-get total-goals-created))
)

(define-read-only (get-total-goals-completed)
  (ok (var-get total-goals-completed))
)

(define-read-only (check-user-goal (user principal) (goal-id uint))
  (ok (default-to false (get exists (map-get? user-goals { user: user, goal-id: goal-id }))))
)

(define-read-only (get-goal-progress (goal-id uint))
  (match (map-get? goals { goal-id: goal-id })
    goal-data
      (let
        (
          (total (get total-micros goal-data))
          (completed (get completed-micros goal-data))
        )
        (if (> total u0)
          (ok (/ (* completed u100) total))
          (ok u0)
        )
      )
    (err err-not-found)
  )
)

;; Public functions
(define-public (register-goal (title (string-ascii 100)) (description (string-ascii 500)) (deadline uint) (priority-level uint))
  (let
    (
      (goal-id (var-get next-goal-id))
      (caller tx-sender)
    )
    (asserts! (> deadline u0) err-invalid-deadline)
    (asserts! (<= priority-level u3) err-invalid-input)
    (asserts! (>= priority-level u1) err-invalid-input)
    (asserts! (> (len title) u0) err-invalid-input)
    
    (map-set goals
      { goal-id: goal-id }
      {
        owner: caller,
        title: title,
        description: description,
        status: status-active,
        created-at: stacks-block-height,
        deadline: deadline,
        total-micros: u0,
        completed-micros: u0,
        priority: priority-level
      }
    )
    
    (map-set user-goals
      { user: caller, goal-id: goal-id }
      { exists: true }
    )
    
    (var-set next-goal-id (+ goal-id u1))
    (var-set total-goals-created (+ (var-get total-goals-created) u1))
    
    (ok goal-id)
  )
)

(define-public (create-micro-aspiration (goal-id uint) (title (string-ascii 200)) (week-number uint) (priority-level uint))
  (let
    (
      (micro-id (var-get next-micro-id))
      (caller tx-sender)
      (goal-data (unwrap! (map-get? goals { goal-id: goal-id }) err-not-found))
    )
    (asserts! (is-eq caller (get owner goal-data)) err-unauthorized)
    (asserts! (not (is-eq (get status goal-data) status-completed)) err-goal-completed)
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (<= priority-level u3) err-invalid-input)
    (asserts! (>= priority-level u1) err-invalid-input)
    
    (map-set micro-aspirations
      { micro-id: micro-id }
      {
        parent-goal-id: goal-id,
        owner: caller,
        title: title,
        week-number: week-number,
        status: status-pending,
        priority: priority-level,
        created-at: stacks-block-height,
        completed-at: none
      }
    )
    
    (map-set goal-micro-mapping
      { goal-id: goal-id, micro-id: micro-id }
      { exists: true }
    )
    
    (map-set goals
      { goal-id: goal-id }
      (merge goal-data { total-micros: (+ (get total-micros goal-data) u1) })
    )
    
    (var-set next-micro-id (+ micro-id u1))
    
    (ok micro-id)
  )
)

(define-public (complete-micro-aspiration (micro-id uint))
  (let
    (
      (micro-data (unwrap! (map-get? micro-aspirations { micro-id: micro-id }) err-not-found))
      (caller tx-sender)
      (goal-id (get parent-goal-id micro-data))
      (goal-data (unwrap! (map-get? goals { goal-id: goal-id }) err-not-found))
    )
    (asserts! (is-eq caller (get owner micro-data)) err-unauthorized)
    (asserts! (not (is-eq (get status micro-data) status-completed)) err-invalid-status)
    
    (map-set micro-aspirations
      { micro-id: micro-id }
      (merge micro-data { 
        status: status-completed,
        completed-at: (some stacks-block-height)
      })
    )
    
    (map-set goals
      { goal-id: goal-id }
      (merge goal-data { completed-micros: (+ (get completed-micros goal-data) u1) })
    )
    
    (ok true)
  )
)

(define-public (update-goal-status (goal-id uint) (new-status uint))
  (let
    (
      (goal-data (unwrap! (map-get? goals { goal-id: goal-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner goal-data)) err-unauthorized)
    (asserts! (<= new-status u4) err-invalid-status)
    (asserts! (>= new-status u1) err-invalid-status)
    
    (map-set goals
      { goal-id: goal-id }
      (merge goal-data { status: new-status })
    )
    
    (if (is-eq new-status status-completed)
      (var-set total-goals-completed (+ (var-get total-goals-completed) u1))
      true
    )
    
    (ok true)
  )
)

(define-public (update-micro-status (micro-id uint) (new-status uint))
  (let
    (
      (micro-data (unwrap! (map-get? micro-aspirations { micro-id: micro-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner micro-data)) err-unauthorized)
    (asserts! (<= new-status u5) err-invalid-status)
    (asserts! (>= new-status u1) err-invalid-status)
    
    (map-set micro-aspirations
      { micro-id: micro-id }
      (merge micro-data { status: new-status })
    )
    
    (ok true)
  )
)

(define-public (delete-goal (goal-id uint))
  (let
    (
      (goal-data (unwrap! (map-get? goals { goal-id: goal-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner goal-data)) err-unauthorized)
    
    (map-delete goals { goal-id: goal-id })
    (map-delete user-goals { user: caller, goal-id: goal-id })
    
    (ok true)
  )
)

;; title: goal-decomposition-pipeline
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

