;; Scope Creep Sentinel Contract
;; Blocks sneaky 'and also learn violin' additions to existing goals

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-input (err u204))
(define-constant err-scope-creep-detected (err u205))
(define-constant err-proposal-pending (err u206))
(define-constant err-invalid-strictness (err u207))
(define-constant err-blocked (err u208))

;; Strictness levels
(define-constant strictness-relaxed u1)
(define-constant strictness-moderate u2)
(define-constant strictness-strict u3)

;; Proposal status
(define-constant proposal-pending u1)
(define-constant proposal-approved u2)
(define-constant proposal-rejected u3)

;; Data Variables
(define-data-var next-scope-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var next-violation-id uint u1)
(define-data-var total-blocked-attempts uint u0)
(define-data-var total-proposals-created uint u0)

;; Data Maps
(define-map goal-scopes
  { scope-id: uint }
  {
    goal-id: uint,
    owner: principal,
    boundary: (string-ascii 300),
    max-additions: uint,
    current-additions: uint,
    strictness-level: uint,
    created-at: uint,
    is-locked: bool
  }
)

(define-map goal-scope-mapping
  { goal-id: uint }
  { scope-id: uint }
)

(define-map change-proposals
  { proposal-id: uint }
  {
    scope-id: uint,
    proposer: principal,
    proposed-addition: (string-ascii 500),
    justification: (string-ascii 500),
    status: uint,
    created-at: uint,
    reviewed-at: (optional uint),
    reviewer: (optional principal)
  }
)

(define-map scope-violations
  { violation-id: uint }
  {
    scope-id: uint,
    violator: principal,
    attempted-addition: (string-ascii 500),
    detected-at: uint,
    severity: uint
  }
)

(define-map blocked-keywords
  { keyword: (string-ascii 50) }
  { is-blocked: bool }
)

;; Initialize common scope creep keywords
(map-set blocked-keywords { keyword: "and also" } { is-blocked: true })
(map-set blocked-keywords { keyword: "additionally" } { is-blocked: true })
(map-set blocked-keywords { keyword: "plus" } { is-blocked: true })
(map-set blocked-keywords { keyword: "while I'm at it" } { is-blocked: true })

;; Read-only functions
(define-read-only (get-goal-scope (scope-id uint))
  (map-get? goal-scopes { scope-id: scope-id })
)

(define-read-only (get-scope-by-goal (goal-id uint))
  (match (map-get? goal-scope-mapping { goal-id: goal-id })
    mapping (map-get? goal-scopes { scope-id: (get scope-id mapping) })
    none
  )
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? change-proposals { proposal-id: proposal-id })
)

(define-read-only (get-violation (violation-id uint))
  (map-get? scope-violations { violation-id: violation-id })
)

(define-read-only (is-keyword-blocked (keyword (string-ascii 50)))
  (ok (default-to false (get is-blocked (map-get? blocked-keywords { keyword: keyword }))))
)

(define-read-only (get-total-blocked-attempts)
  (ok (var-get total-blocked-attempts))
)

(define-read-only (get-total-proposals)
  (ok (var-get total-proposals-created))
)

(define-read-only (check-scope-available (goal-id uint))
  (let
    (
      (mapping (map-get? goal-scope-mapping { goal-id: goal-id }))
    )
    (if (is-some mapping)
      (match (map-get? goal-scopes { scope-id: (get scope-id (unwrap-panic mapping)) })
        scope-data (ok (< (get current-additions scope-data) (get max-additions scope-data)))
        (ok false)
      )
      (ok true)
    )
  )
)

;; Public functions
(define-public (define-goal-scope (goal-id uint) (boundary (string-ascii 300)) (max-additions uint) (strictness uint))
  (let
    (
      (scope-id (var-get next-scope-id))
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? goal-scope-mapping { goal-id: goal-id })) err-already-exists)
    (asserts! (<= strictness u3) err-invalid-strictness)
    (asserts! (>= strictness u1) err-invalid-strictness)
    (asserts! (> (len boundary) u0) err-invalid-input)
    
    (map-set goal-scopes
      { scope-id: scope-id }
      {
        goal-id: goal-id,
        owner: caller,
        boundary: boundary,
        max-additions: max-additions,
        current-additions: u0,
        strictness-level: strictness,
        created-at: stacks-block-height,
        is-locked: false
      }
    )
    
    (map-set goal-scope-mapping
      { goal-id: goal-id }
      { scope-id: scope-id }
    )
    
    (var-set next-scope-id (+ scope-id u1))
    
    (ok scope-id)
  )
)

(define-public (validate-addition (goal-id uint) (proposed-addition (string-ascii 500)))
  (let
    (
      (mapping (map-get? goal-scope-mapping { goal-id: goal-id }))
      (caller tx-sender)
    )
    (match mapping
      map-value
        (match (map-get? goal-scopes { scope-id: (get scope-id map-value) })
          scope-data
            (if (is-eq caller (get owner scope-data))
              (if (not (get is-locked scope-data))
                (if (>= (get current-additions scope-data) (get max-additions scope-data))
                  (begin
                    (var-set total-blocked-attempts (+ (var-get total-blocked-attempts) u1))
                    (err err-scope-creep-detected)
                  )
                  (ok true)
                )
                (err err-blocked)
              )
              (err err-unauthorized)
            )
          (err err-not-found)
        )
      (err err-not-found)
    )
  )
)

(define-public (propose-change (goal-id uint) (proposed-addition (string-ascii 500)) (justification (string-ascii 500)))
  (let
    (
      (proposal-id (var-get next-proposal-id))
      (mapping (unwrap! (map-get? goal-scope-mapping { goal-id: goal-id }) err-not-found))
      (scope-data (unwrap! (map-get? goal-scopes { scope-id: (get scope-id mapping) }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner scope-data)) err-unauthorized)
    (asserts! (> (len proposed-addition) u0) err-invalid-input)
    (asserts! (> (len justification) u0) err-invalid-input)
    
    (map-set change-proposals
      { proposal-id: proposal-id }
      {
        scope-id: (get scope-id mapping),
        proposer: caller,
        proposed-addition: proposed-addition,
        justification: justification,
        status: proposal-pending,
        created-at: stacks-block-height,
        reviewed-at: none,
        reviewer: none
      }
    )
    
    (var-set next-proposal-id (+ proposal-id u1))
    (var-set total-proposals-created (+ (var-get total-proposals-created) u1))
    
    (ok proposal-id)
  )
)

(define-public (approve-proposal (proposal-id uint))
  (let
    (
      (proposal-data (unwrap! (map-get? change-proposals { proposal-id: proposal-id }) err-not-found))
      (scope-data (unwrap! (map-get? goal-scopes { scope-id: (get scope-id proposal-data) }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner scope-data)) err-unauthorized)
    (asserts! (is-eq (get status proposal-data) proposal-pending) err-invalid-input)
    
    (map-set change-proposals
      { proposal-id: proposal-id }
      (merge proposal-data {
        status: proposal-approved,
        reviewed-at: (some stacks-block-height),
        reviewer: (some caller)
      })
    )
    
    (map-set goal-scopes
      { scope-id: (get scope-id proposal-data) }
      (merge scope-data { current-additions: (+ (get current-additions scope-data) u1) })
    )
    
    (ok true)
  )
)

(define-public (reject-proposal (proposal-id uint))
  (let
    (
      (proposal-data (unwrap! (map-get? change-proposals { proposal-id: proposal-id }) err-not-found))
      (scope-data (unwrap! (map-get? goal-scopes { scope-id: (get scope-id proposal-data) }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner scope-data)) err-unauthorized)
    (asserts! (is-eq (get status proposal-data) proposal-pending) err-invalid-input)
    
    (map-set change-proposals
      { proposal-id: proposal-id }
      (merge proposal-data {
        status: proposal-rejected,
        reviewed-at: (some stacks-block-height),
        reviewer: (some caller)
      })
    )
    
    (ok true)
  )
)

(define-public (lock-scope (scope-id uint))
  (let
    (
      (scope-data (unwrap! (map-get? goal-scopes { scope-id: scope-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner scope-data)) err-unauthorized)
    
    (map-set goal-scopes
      { scope-id: scope-id }
      (merge scope-data { is-locked: true })
    )
    
    (ok true)
  )
)

(define-public (unlock-scope (scope-id uint))
  (let
    (
      (scope-data (unwrap! (map-get? goal-scopes { scope-id: scope-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner scope-data)) err-unauthorized)
    
    (map-set goal-scopes
      { scope-id: scope-id }
      (merge scope-data { is-locked: false })
    )
    
    (ok true)
  )
)

(define-public (add-blocked-keyword (keyword (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set blocked-keywords { keyword: keyword } { is-blocked: true })
    (ok true)
  )
)

;; Private functions
(define-private (record-violation (scope-id uint) (violator principal) (attempted-addition (string-ascii 500)) (severity uint))
  (let
    (
      (violation-id (var-get next-violation-id))
    )
    (map-set scope-violations
      { violation-id: violation-id }
      {
        scope-id: scope-id,
        violator: violator,
        attempted-addition: attempted-addition,
        detected-at: stacks-block-height,
        severity: severity
      }
    )
    
    (var-set next-violation-id (+ violation-id u1))
    (ok violation-id)
  )
)

;; title: scope-creep-sentinel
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

