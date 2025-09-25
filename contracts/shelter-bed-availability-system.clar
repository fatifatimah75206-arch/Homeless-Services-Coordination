;; Shelter Bed Availability System Contract
;; Real-time housing availability and intake coordination across shelters
;; Facilitates bed inventory management, intake coordination, and emergency response

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only u300)
(define-constant err-unauthorized u301)
(define-constant err-not-found u302)
(define-constant err-already-exists u303)
(define-constant err-invalid-input u304)
(define-constant err-no-availability u305)
(define-constant err-shelter-inactive u306)
(define-constant err-bed-occupied u307)
(define-constant err-waitlist-full u308)

;; Data Variables
(define-data-var shelter-id-counter uint u0)
(define-data-var client-id-counter uint u0)
(define-data-var placement-id-counter uint u0)
(define-data-var waitlist-id-counter uint u0)
(define-data-var total-shelters uint u0)
(define-data-var total-clients uint u0)
(define-data-var total-placements uint u0)

;; Data Maps
;; Shelter registry with bed inventory
(define-map shelters
  { shelter-id: uint }
  {
    name: (string-ascii 120),
    location: (string-ascii 150),
    operator: principal,
    total-beds: uint,
    available-beds: uint,
    bed-types: (string-ascii 100), ;; single, family, accessible, etc.
    services-offered: (string-ascii 200),
    intake-hours: (string-ascii 100),
    emergency-capacity: uint,
    last-updated: uint,
    active: bool
  }
)

;; Client records for intake coordination
(define-map clients
  { client-id: uint }
  {
    user: principal,
    name: (string-ascii 100),
    demographics: (string-ascii 100), ;; age, family size, accessibility needs
    priority-level: uint, ;; 1-5, with 5 being highest priority
    special-needs: (string-ascii 150),
    current-status: (string-ascii 50), ;; seeking, placed, exited
    intake-date: uint,
    case-manager: (optional principal),
    active: bool
  }
)

;; Bed placements and occupancy tracking
(define-map placements
  { placement-id: uint }
  {
    client-id: uint,
    shelter-id: uint,
    bed-number: uint,
    placement-date: uint,
    expected-length: uint, ;; days
    placement-type: (string-ascii 50), ;; emergency, transitional, long-term
    services-plan: (string-ascii 200),
    status: (string-ascii 30), ;; active, completed, transferred
    exit-date: uint,
    exit-reason: (string-ascii 100)
  }
)

;; Waitlist management
(define-map waitlist
  { waitlist-id: uint }
  {
    client-id: uint,
    preferred-shelters: (string-ascii 100), ;; comma-separated shelter IDs
    priority-score: uint,
    added-date: uint,
    estimated-wait: uint, ;; days
    status: (string-ascii 30), ;; waiting, offered, expired
    notes: (string-ascii 200)
  }
)

;; Bed inventory tracking by shelter
(define-map bed-inventory
  { shelter-id: uint, bed-number: uint }
  {
    bed-type: (string-ascii 30),
    accessibility-features: (string-ascii 100),
    occupancy-status: (string-ascii 20), ;; available, occupied, maintenance
    current-occupant: (optional uint), ;; client-id
    last-cleaned: uint,
    maintenance-notes: (string-ascii 150)
  }
)

;; Emergency response protocols
(define-map emergency-protocols
  { protocol-id: uint }
  {
    protocol-name: (string-ascii 100),
    trigger-conditions: (string-ascii 200), ;; weather, capacity, health crisis
    activation-threshold: uint,
    response-actions: (string-ascii 250),
    participating-shelters: (string-ascii 150),
    active: bool
  }
)

;; Service integration tracking
(define-map shelter-services
  { shelter-id: uint, service-type: (string-ascii 50) }
  {
    service-description: (string-ascii 150),
    provider: (string-ascii 100),
    availability: (string-ascii 100),
    capacity: uint,
    current-utilization: uint
  }
)

;; Public Functions

;; Register a new shelter
(define-public (register-shelter (name (string-ascii 120))
                                (location (string-ascii 150))
                                (total-beds uint)
                                (bed-types (string-ascii 100))
                                (services-offered (string-ascii 200))
                                (intake-hours (string-ascii 100))
                                (emergency-capacity uint))
  (let (
    (new-shelter-id (+ (var-get shelter-id-counter) u1))
    (current-block stacks-block-height)
  )
    ;; Validate inputs
    (asserts! (> (len name) u0) (err err-invalid-input))
    (asserts! (> total-beds u0) (err err-invalid-input))
    ;; Register shelter
    (map-set shelters { shelter-id: new-shelter-id }
      {
        name: name,
        location: location,
        operator: tx-sender,
        total-beds: total-beds,
        available-beds: total-beds,
        bed-types: bed-types,
        services-offered: services-offered,
        intake-hours: intake-hours,
        emergency-capacity: emergency-capacity,
        last-updated: current-block,
        active: true
      }
    )
    ;; Update counters
    (var-set shelter-id-counter new-shelter-id)
    (var-set total-shelters (+ (var-get total-shelters) u1))
    (ok new-shelter-id)
  )
)

;; Register a client for services
(define-public (register-client (name (string-ascii 100))
                               (demographics (string-ascii 100))
                               (priority-level uint)
                               (special-needs (string-ascii 150))
                               (case-manager (optional principal)))
  (let (
    (new-client-id (+ (var-get client-id-counter) u1))
    (current-block stacks-block-height)
  )
    ;; Validate inputs
    (asserts! (> (len name) u0) (err err-invalid-input))
    (asserts! (and (>= priority-level u1) (<= priority-level u5)) (err err-invalid-input))
    ;; Register client
    (map-set clients { client-id: new-client-id }
      {
        user: tx-sender,
        name: name,
        demographics: demographics,
        priority-level: priority-level,
        special-needs: special-needs,
        current-status: "seeking",
        intake-date: current-block,
        case-manager: case-manager,
        active: true
      }
    )
    ;; Update counters
    (var-set client-id-counter new-client-id)
    (var-set total-clients (+ (var-get total-clients) u1))
    (ok new-client-id)
  )
)

;; Update bed availability (shelter operators only)
(define-public (update-bed-availability (shelter-id uint) (available-beds uint))
  (let (
    (shelter (unwrap! (map-get? shelters { shelter-id: shelter-id }) (err err-not-found)))
    (current-block stacks-block-height)
  )
    ;; Only shelter operator can update availability
    (asserts! (is-eq tx-sender (get operator shelter)) (err err-unauthorized))
    (asserts! (get active shelter) (err err-shelter-inactive))
    (asserts! (<= available-beds (get total-beds shelter)) (err err-invalid-input))
    ;; Update availability
    (map-set shelters { shelter-id: shelter-id }
      (merge shelter {
        available-beds: available-beds,
        last-updated: current-block
      })
    )
    (ok true)
  )
)

;; Place client in available bed
(define-public (place-client (client-id uint)
                            (shelter-id uint)
                            (bed-number uint)
                            (placement-type (string-ascii 50))
                            (expected-length uint)
                            (services-plan (string-ascii 200)))
  (let (
    (client (unwrap! (map-get? clients { client-id: client-id }) (err err-not-found)))
    (shelter (unwrap! (map-get? shelters { shelter-id: shelter-id }) (err err-not-found)))
    (new-placement-id (+ (var-get placement-id-counter) u1))
    (current-block stacks-block-height)
  )
    ;; Validate placement
    (asserts! (get active client) (err err-not-found))
    (asserts! (get active shelter) (err err-shelter-inactive))
    (asserts! (> (get available-beds shelter) u0) (err err-no-availability))
    (asserts! (<= bed-number (get total-beds shelter)) (err err-invalid-input))
    ;; Check if bed is available
    (match (map-get? bed-inventory { shelter-id: shelter-id, bed-number: bed-number })
      bed-info (asserts! (is-eq (get occupancy-status bed-info) "available") (err err-bed-occupied))
      true ;; Bed not yet in inventory, assume available
    )
    ;; Create placement
    (map-set placements { placement-id: new-placement-id }
      {
        client-id: client-id,
        shelter-id: shelter-id,
        bed-number: bed-number,
        placement-date: current-block,
        expected-length: expected-length,
        placement-type: placement-type,
        services-plan: services-plan,
        status: "active",
        exit-date: u0,
        exit-reason: ""
      }
    )
    ;; Update bed inventory
    (map-set bed-inventory { shelter-id: shelter-id, bed-number: bed-number }
      {
        bed-type: "standard",
        accessibility-features: "",
        occupancy-status: "occupied",
        current-occupant: (some client-id),
        last-cleaned: current-block,
        maintenance-notes: ""
      }
    )
    ;; Update client status
    (map-set clients { client-id: client-id }
      (merge client { current-status: "placed" })
    )
    ;; Update shelter availability
    (map-set shelters { shelter-id: shelter-id }
      (merge shelter {
        available-beds: (- (get available-beds shelter) u1),
        last-updated: current-block
      })
    )
    ;; Update counters
    (var-set placement-id-counter new-placement-id)
    (var-set total-placements (+ (var-get total-placements) u1))
    (ok new-placement-id)
  )
)

;; Add client to waitlist
(define-public (add-to-waitlist (client-id uint)
                               (preferred-shelters (string-ascii 100))
                               (notes (string-ascii 200)))
  (let (
    (client (unwrap! (map-get? clients { client-id: client-id }) (err err-not-found)))
    (new-waitlist-id (+ (var-get waitlist-id-counter) u1))
    (current-block stacks-block-height)
    (priority-score (calculate-priority-score (get priority-level client) current-block))
  )
    ;; Validate waitlist addition
    (asserts! (get active client) (err err-not-found))
    (asserts! (is-eq (get current-status client) "seeking") (err err-invalid-input))
    ;; Add to waitlist
    (map-set waitlist { waitlist-id: new-waitlist-id }
      {
        client-id: client-id,
        preferred-shelters: preferred-shelters,
        priority-score: priority-score,
        added-date: current-block,
        estimated-wait: u7, ;; Default 7 days
        status: "waiting",
        notes: notes
      }
    )
    ;; Update counter
    (var-set waitlist-id-counter new-waitlist-id)
    (ok new-waitlist-id)
  )
)

;; Process client exit from shelter
(define-public (process-exit (placement-id uint) (exit-reason (string-ascii 100)))
  (let (
    (placement (unwrap! (map-get? placements { placement-id: placement-id }) (err err-not-found)))
    (shelter (unwrap! (map-get? shelters { shelter-id: (get shelter-id placement) }) (err err-not-found)))
    (client (unwrap! (map-get? clients { client-id: (get client-id placement) }) (err err-not-found)))
    (current-block stacks-block-height)
  )
    ;; Validate exit processing
    (asserts! (is-eq (get status placement) "active") (err err-invalid-input))
    ;; Only shelter operator or case manager can process exit
    (asserts! (or (is-eq tx-sender (get operator shelter))
                  (match (get case-manager client) cm (is-eq tx-sender cm) false)) (err err-unauthorized))
    ;; Update placement
    (map-set placements { placement-id: placement-id }
      (merge placement {
        status: "completed",
        exit-date: current-block,
        exit-reason: exit-reason
      })
    )
    ;; Free up bed
    (map-set bed-inventory { shelter-id: (get shelter-id placement), bed-number: (get bed-number placement) }
      {
        bed-type: "standard",
        accessibility-features: "",
        occupancy-status: "available",
        current-occupant: none,
        last-cleaned: current-block,
        maintenance-notes: "Ready for next occupant"
      }
    )
    ;; Update shelter availability
    (map-set shelters { shelter-id: (get shelter-id placement) }
      (merge shelter {
        available-beds: (+ (get available-beds shelter) u1),
        last-updated: current-block
      })
    )
    ;; Update client status
    (map-set clients { client-id: (get client-id placement) }
      (merge client { current-status: "exited" })
    )
    (ok true)
  )
)

;; Emergency bed activation
(define-public (activate-emergency-capacity (shelter-id uint))
  (let (
    (shelter (unwrap! (map-get? shelters { shelter-id: shelter-id }) (err err-not-found)))
    (current-block stacks-block-height)
  )
    ;; Only shelter operator or contract owner can activate emergency capacity
    (asserts! (or (is-eq tx-sender (get operator shelter)) (is-eq tx-sender contract-owner)) (err err-unauthorized))
    (asserts! (get active shelter) (err err-shelter-inactive))
    ;; Activate emergency capacity
    (map-set shelters { shelter-id: shelter-id }
      (merge shelter {
        available-beds: (+ (get available-beds shelter) (get emergency-capacity shelter)),
        total-beds: (+ (get total-beds shelter) (get emergency-capacity shelter)),
        last-updated: current-block
      })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get shelter information
(define-read-only (get-shelter (shelter-id uint))
  (map-get? shelters { shelter-id: shelter-id })
)

;; Get client information
(define-read-only (get-client (client-id uint))
  (map-get? clients { client-id: client-id })
)

;; Get placement details
(define-read-only (get-placement (placement-id uint))
  (map-get? placements { placement-id: placement-id })
)

;; Get waitlist entry
(define-read-only (get-waitlist-entry (waitlist-id uint))
  (map-get? waitlist { waitlist-id: waitlist-id })
)

;; Get bed status
(define-read-only (get-bed-status (shelter-id uint) (bed-number uint))
  (map-get? bed-inventory { shelter-id: shelter-id, bed-number: bed-number })
)

;; Get system-wide statistics
(define-read-only (get-system-stats)
  {
    total-shelters: (var-get total-shelters),
    total-clients: (var-get total-clients),
    total-placements: (var-get total-placements),
    current-shelter-count: (var-get shelter-id-counter),
    current-client-count: (var-get client-id-counter),
    current-waitlist-count: (var-get waitlist-id-counter)
  }
)

;; Check available beds across all shelters
(define-read-only (check-availability-summary)
  ;; Simplified implementation - would aggregate across all shelters in full version
  {
    message: "Use get-shelter to check individual shelter availability",
    total-registered-shelters: (var-get total-shelters)
  }
)

;; Private Functions

;; Calculate priority score for waitlist
(define-private (calculate-priority-score (priority-level uint) (intake-date uint))
  (let (
    (time-factor (/ (- stacks-block-height intake-date) u1440)) ;; Days since intake
    (priority-factor (* priority-level u10))
  )
    (+ priority-factor time-factor)
  )
)

;; Check if shelter has emergency capacity
(define-private (has-emergency-capacity (shelter-id uint))
  (match (map-get? shelters { shelter-id: shelter-id })
    shelter (> (get emergency-capacity shelter) u0)
    false
  )
)

;; Validate bed placement eligibility
(define-private (validate-placement-eligibility (client-id uint) (shelter-id uint))
  (match (map-get? clients { client-id: client-id })
    client (match (map-get? shelters { shelter-id: shelter-id })
             shelter (and (get active client) (get active shelter) (> (get available-beds shelter) u0))
             false
           )
    false
  )
)
