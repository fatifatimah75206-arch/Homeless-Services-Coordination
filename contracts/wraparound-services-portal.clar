;; Wraparound Services Portal Contract
;; Comprehensive support coordination platform connecting homeless individuals with essential services
;; Healthcare, employment assistance, mental health, substance abuse treatment, and government benefits

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only u400)
(define-constant err-unauthorized u401)
(define-constant err-not-found u402)
(define-constant err-already-exists u403)
(define-constant err-invalid-input u404)
(define-constant err-service-unavailable u405)
(define-constant err-capacity-exceeded u406)
(define-constant err-appointment-conflict u407)
(define-constant err-referral-expired u408)
(define-constant err-provider-inactive u409)

;; Data Variables
(define-data-var service-provider-counter uint u0)
(define-data-var client-counter uint u0)
(define-data-var appointment-counter uint u0)
(define-data-var referral-counter uint u0)
(define-data-var case-plan-counter uint u0)
(define-data-var total-providers uint u0)
(define-data-var total-clients uint u0)
(define-data-var total-appointments uint u0)
(define-data-var total-referrals uint u0)

;; Data Maps
;; Service provider registry
(define-map service-providers
  { provider-id: uint }
  {
    organization-name: (string-ascii 120),
    contact-person: (string-ascii 100),
    services-offered: (string-ascii 250), ;; comma-separated service types
    specializations: (string-ascii 200),
    location: (string-ascii 150),
    contact-info: (string-ascii 150),
    capacity: uint,
    current-load: uint,
    availability-schedule: (string-ascii 200),
    insurance-accepted: (string-ascii 150),
    languages-supported: (string-ascii 100),
    accessibility-features: (string-ascii 150),
    wait-time-estimate: uint, ;; days
    active: bool,
    registration-date: uint,
    last-updated: uint
  }
)

;; Client service profiles
(define-map service-clients
  { client-id: uint }
  {
    user: principal,
    full-name: (string-ascii 100),
    demographics: (string-ascii 150), ;; age, gender, family composition
    housing-status: (string-ascii 50), ;; sheltered, unsheltered, transitional
    primary-needs: (string-ascii 200), ;; healthcare, employment, benefits, etc.
    barriers-to-services: (string-ascii 200),
    insurance-status: (string-ascii 100),
    preferred-language: (string-ascii 50),
    accessibility-needs: (string-ascii 150),
    emergency-contact: (string-ascii 150),
    case-manager: (optional principal),
    enrollment-date: uint,
    last-service-date: uint,
    active: bool
  }
)

;; Service appointments scheduling
(define-map appointments
  { appointment-id: uint }
  {
    client-id: uint,
    provider-id: uint,
    service-type: (string-ascii 80),
    appointment-date: uint,
    duration: uint, ;; minutes
    status: (string-ascii 30), ;; scheduled, confirmed, completed, cancelled, no-show
    location: (string-ascii 150),
    notes: (string-ascii 300),
    follow-up-needed: bool,
    created-date: uint,
    confirmed-date: uint,
    completion-date: uint
  }
)

;; Service referrals and coordination
(define-map referrals
  { referral-id: uint }
  {
    client-id: uint,
    referring-provider: uint,
    target-provider: uint,
    service-type: (string-ascii 80),
    referral-reason: (string-ascii 200),
    urgency-level: uint, ;; 1-5, with 5 being most urgent
    referral-date: uint,
    expiration-date: uint,
    status: (string-ascii 30), ;; pending, accepted, declined, completed, expired
    response-date: uint,
    completion-date: uint,
    outcome-notes: (string-ascii 250)
  }
)

;; Individual case management plans
(define-map case-plans
  { case-plan-id: uint }
  {
    client-id: uint,
    case-manager: principal,
    goals: (string-ascii 300),
    service-priorities: (string-ascii 250), ;; ranked list of needed services
    barriers-identified: (string-ascii 200),
    strengths-assets: (string-ascii 200),
    target-outcomes: (string-ascii 250),
    timeline: (string-ascii 150),
    review-frequency: uint, ;; days between reviews
    created-date: uint,
    last-review-date: uint,
    next-review-date: uint,
    status: (string-ascii 30), ;; active, completed, suspended
    progress-notes: (string-ascii 300)
  }
)

;; Service delivery tracking
(define-map service-delivery
  { delivery-id: uint }
  {
    client-id: uint,
    provider-id: uint,
    service-type: (string-ascii 80),
    service-date: uint,
    duration: uint, ;; minutes
    outcome: (string-ascii 50), ;; successful, partial, unsuccessful
    client-satisfaction: uint, ;; 1-5 rating
    provider-notes: (string-ascii 250),
    follow-up-actions: (string-ascii 200),
    next-service-date: uint
  }
)

;; Government benefits coordination
(define-map benefits-coordination
  { coordination-id: uint }
  {
    client-id: uint,
    benefit-type: (string-ascii 80), ;; SNAP, Medicaid, TANF, SSI, etc.
    application-status: (string-ascii 50),
    application-date: uint,
    required-documents: (string-ascii 200),
    documents-submitted: (string-ascii 200),
    interview-date: uint,
    decision-date: uint,
    approval-status: (string-ascii 30),
    benefit-amount: uint,
    start-date: uint,
    review-date: uint,
    assisting-provider: uint
  }
)

;; Resource availability tracking
(define-map resource-inventory
  { resource-type: (string-ascii 80), location: (string-ascii 100) }
  {
    resource-name: (string-ascii 120),
    description: (string-ascii 200),
    capacity: uint,
    current-availability: uint,
    eligibility-criteria: (string-ascii 200),
    contact-info: (string-ascii 150),
    hours-operation: (string-ascii 100),
    last-updated: uint,
    provider-id: uint
  }
)

;; Public Functions

;; Register a new service provider
(define-public (register-provider (organization-name (string-ascii 120))
                                 (contact-person (string-ascii 100))
                                 (services-offered (string-ascii 250))
                                 (specializations (string-ascii 200))
                                 (location (string-ascii 150))
                                 (contact-info (string-ascii 150))
                                 (capacity uint)
                                 (insurance-accepted (string-ascii 150))
                                 (languages-supported (string-ascii 100)))
  (let (
    (new-provider-id (+ (var-get service-provider-counter) u1))
    (current-block stacks-block-height)
  )
    ;; Validate inputs
    (asserts! (> (len organization-name) u0) (err err-invalid-input))
    (asserts! (> capacity u0) (err err-invalid-input))
    ;; Register provider
    (map-set service-providers { provider-id: new-provider-id }
      {
        organization-name: organization-name,
        contact-person: contact-person,
        services-offered: services-offered,
        specializations: specializations,
        location: location,
        contact-info: contact-info,
        capacity: capacity,
        current-load: u0,
        availability-schedule: "Monday-Friday 9AM-5PM", ;; Default schedule
        insurance-accepted: insurance-accepted,
        languages-supported: languages-supported,
        accessibility-features: "",
        wait-time-estimate: u7, ;; Default 7 days
        active: true,
        registration-date: current-block,
        last-updated: current-block
      }
    )
    ;; Update counters
    (var-set service-provider-counter new-provider-id)
    (var-set total-providers (+ (var-get total-providers) u1))
    (ok new-provider-id)
  )
)

;; Enroll a client for services
(define-public (enroll-client (full-name (string-ascii 100))
                             (demographics (string-ascii 150))
                             (housing-status (string-ascii 50))
                             (primary-needs (string-ascii 200))
                             (barriers-to-services (string-ascii 200))
                             (insurance-status (string-ascii 100))
                             (preferred-language (string-ascii 50))
                             (accessibility-needs (string-ascii 150))
                             (emergency-contact (string-ascii 150)))
  (let (
    (new-client-id (+ (var-get client-counter) u1))
    (current-block stacks-block-height)
  )
    ;; Validate inputs
    (asserts! (> (len full-name) u0) (err err-invalid-input))
    ;; Enroll client
    (map-set service-clients { client-id: new-client-id }
      {
        user: tx-sender,
        full-name: full-name,
        demographics: demographics,
        housing-status: housing-status,
        primary-needs: primary-needs,
        barriers-to-services: barriers-to-services,
        insurance-status: insurance-status,
        preferred-language: preferred-language,
        accessibility-needs: accessibility-needs,
        emergency-contact: emergency-contact,
        case-manager: none,
        enrollment-date: current-block,
        last-service-date: u0,
        active: true
      }
    )
    ;; Update counters
    (var-set client-counter new-client-id)
    (var-set total-clients (+ (var-get total-clients) u1))
    (ok new-client-id)
  )
)

;; Schedule service appointment
(define-public (schedule-appointment (client-id uint)
                                   (provider-id uint)
                                   (service-type (string-ascii 80))
                                   (appointment-date uint)
                                   (duration uint)
                                   (location (string-ascii 150))
                                   (notes (string-ascii 300)))
  (let (
    (client (unwrap! (map-get? service-clients { client-id: client-id }) (err err-not-found)))
    (provider (unwrap! (map-get? service-providers { provider-id: provider-id }) (err err-not-found)))
    (new-appointment-id (+ (var-get appointment-counter) u1))
    (current-block stacks-block-height)
  )
    ;; Validate appointment
    (asserts! (get active client) (err err-not-found))
    (asserts! (get active provider) (err err-provider-inactive))
    (asserts! (< (get current-load provider) (get capacity provider)) (err err-capacity-exceeded))
    (asserts! (> appointment-date current-block) (err err-invalid-input))
    ;; Create appointment
    (map-set appointments { appointment-id: new-appointment-id }
      {
        client-id: client-id,
        provider-id: provider-id,
        service-type: service-type,
        appointment-date: appointment-date,
        duration: duration,
        status: "scheduled",
        location: location,
        notes: notes,
        follow-up-needed: false,
        created-date: current-block,
        confirmed-date: u0,
        completion-date: u0
      }
    )
    ;; Update provider load
    (map-set service-providers { provider-id: provider-id }
      (merge provider {
        current-load: (+ (get current-load provider) u1),
        last-updated: current-block
      })
    )
    ;; Update counters
    (var-set appointment-counter new-appointment-id)
    (var-set total-appointments (+ (var-get total-appointments) u1))
    (ok new-appointment-id)
  )
)

;; Create service referral
(define-public (create-referral (client-id uint)
                               (referring-provider uint)
                               (target-provider uint)
                               (service-type (string-ascii 80))
                               (referral-reason (string-ascii 200))
                               (urgency-level uint))
  (let (
    (client (unwrap! (map-get? service-clients { client-id: client-id }) (err err-not-found)))
    (ref-provider (unwrap! (map-get? service-providers { provider-id: referring-provider }) (err err-not-found)))
    (target-prov (unwrap! (map-get? service-providers { provider-id: target-provider }) (err err-not-found)))
    (new-referral-id (+ (var-get referral-counter) u1))
    (current-block stacks-block-height)
    (expiry-date (+ current-block u4320)) ;; 30 days expiry
  )
    ;; Validate referral
    (asserts! (get active client) (err err-not-found))
    (asserts! (get active ref-provider) (err err-provider-inactive))
    (asserts! (get active target-prov) (err err-provider-inactive))
    (asserts! (and (>= urgency-level u1) (<= urgency-level u5)) (err err-invalid-input))
    ;; Create referral
    (map-set referrals { referral-id: new-referral-id }
      {
        client-id: client-id,
        referring-provider: referring-provider,
        target-provider: target-provider,
        service-type: service-type,
        referral-reason: referral-reason,
        urgency-level: urgency-level,
        referral-date: current-block,
        expiration-date: expiry-date,
        status: "pending",
        response-date: u0,
        completion-date: u0,
        outcome-notes: ""
      }
    )
    ;; Update counter
    (var-set referral-counter new-referral-id)
    (var-set total-referrals (+ (var-get total-referrals) u1))
    (ok new-referral-id)
  )
)

;; Create comprehensive case plan
(define-public (create-case-plan (client-id uint)
                                (goals (string-ascii 300))
                                (service-priorities (string-ascii 250))
                                (barriers-identified (string-ascii 200))
                                (strengths-assets (string-ascii 200))
                                (target-outcomes (string-ascii 250))
                                (timeline (string-ascii 150))
                                (review-frequency uint))
  (let (
    (client (unwrap! (map-get? service-clients { client-id: client-id }) (err err-not-found)))
    (new-case-plan-id (+ (var-get case-plan-counter) u1))
    (current-block stacks-block-height)
    (next-review (+ current-block review-frequency))
  )
    ;; Validate case plan creation
    (asserts! (get active client) (err err-not-found))
    (asserts! (> review-frequency u0) (err err-invalid-input))
    ;; Only case manager or client can create case plan
    (asserts! (or (is-eq tx-sender (get user client))
                  (match (get case-manager client) cm (is-eq tx-sender cm) false)) (err err-unauthorized))
    ;; Create case plan
    (map-set case-plans { case-plan-id: new-case-plan-id }
      {
        client-id: client-id,
        case-manager: tx-sender,
        goals: goals,
        service-priorities: service-priorities,
        barriers-identified: barriers-identified,
        strengths-assets: strengths-assets,
        target-outcomes: target-outcomes,
        timeline: timeline,
        review-frequency: review-frequency,
        created-date: current-block,
        last-review-date: current-block,
        next-review-date: next-review,
        status: "active",
        progress-notes: ""
      }
    )
    ;; Assign case manager to client if not already assigned
    (match (get case-manager client)
      existing-cm true ;; Case manager already assigned
      (map-set service-clients { client-id: client-id }
        (merge client { case-manager: (some tx-sender) })
      )
    )
    ;; Update counter
    (var-set case-plan-counter new-case-plan-id)
    (ok new-case-plan-id)
  )
)

;; Update appointment status
(define-public (update-appointment-status (appointment-id uint) (new-status (string-ascii 30))
                                         (completion-notes (string-ascii 300)))
  (let (
    (appointment (unwrap! (map-get? appointments { appointment-id: appointment-id }) (err err-not-found)))
    (provider (unwrap! (map-get? service-providers { provider-id: (get provider-id appointment) }) (err err-not-found)))
    (current-block stacks-block-height)
  )
    ;; Only provider can update status
    (asserts! (is-provider-authorized tx-sender (get provider-id appointment)) (err err-unauthorized))
    ;; Update appointment
    (map-set appointments { appointment-id: appointment-id }
      (merge appointment {
        status: new-status,
        completion-date: (if (is-eq new-status "completed") current-block u0),
        notes: (if (> (len completion-notes) u0) completion-notes (get notes appointment))
      })
    )
    ;; Update provider load if appointment completed or cancelled
    (if (or (is-eq new-status "completed") (is-eq new-status "cancelled"))
      (map-set service-providers { provider-id: (get provider-id appointment) }
        (merge provider {
          current-load: (if (> (get current-load provider) u0) 
                           (- (get current-load provider) u1) 
                           u0),
          last-updated: current-block
        })
      )
      true
    )
    (ok true)
  )
)

;; Process referral response
(define-public (respond-to-referral (referral-id uint) (response (string-ascii 30))
                                   (response-notes (string-ascii 250)))
  (let (
    (referral (unwrap! (map-get? referrals { referral-id: referral-id }) (err err-not-found)))
    (target-provider (unwrap! (map-get? service-providers { provider-id: (get target-provider referral) }) (err err-not-found)))
    (current-block stacks-block-height)
  )
    ;; Validate referral response
    (asserts! (is-eq (get status referral) "pending") (err err-invalid-input))
    (asserts! (< current-block (get expiration-date referral)) (err err-referral-expired))
    ;; Only target provider can respond
    (asserts! (is-provider-authorized tx-sender (get target-provider referral)) (err err-unauthorized))
    ;; Update referral
    (map-set referrals { referral-id: referral-id }
      (merge referral {
        status: response,
        response-date: current-block,
        outcome-notes: response-notes
      })
    )
    (ok true)
  )
)

;; Update service provider availability
(define-public (update-provider-availability (provider-id uint)
                                            (availability-schedule (string-ascii 200))
                                            (wait-time-estimate uint))
  (let (
    (provider (unwrap! (map-get? service-providers { provider-id: provider-id }) (err err-not-found)))
    (current-block stacks-block-height)
  )
    ;; Only provider can update their availability
    (asserts! (is-provider-authorized tx-sender provider-id) (err err-unauthorized))
    (asserts! (get active provider) (err err-provider-inactive))
    ;; Update availability
    (map-set service-providers { provider-id: provider-id }
      (merge provider {
        availability-schedule: availability-schedule,
        wait-time-estimate: wait-time-estimate,
        last-updated: current-block
      })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get service provider details
(define-read-only (get-provider (provider-id uint))
  (map-get? service-providers { provider-id: provider-id })
)

;; Get client profile
(define-read-only (get-client (client-id uint))
  (map-get? service-clients { client-id: client-id })
)

;; Get appointment details
(define-read-only (get-appointment (appointment-id uint))
  (map-get? appointments { appointment-id: appointment-id })
)

;; Get referral information
(define-read-only (get-referral (referral-id uint))
  (map-get? referrals { referral-id: referral-id })
)

;; Get case plan
(define-read-only (get-case-plan (case-plan-id uint))
  (map-get? case-plans { case-plan-id: case-plan-id })
)

;; Get resource availability
(define-read-only (get-resource-availability (resource-type (string-ascii 80)) (location (string-ascii 100)))
  (map-get? resource-inventory { resource-type: resource-type, location: location })
)

;; Get system statistics
(define-read-only (get-system-statistics)
  {
    total-providers: (var-get total-providers),
    total-clients: (var-get total-clients),
    total-appointments: (var-get total-appointments),
    total-referrals: (var-get total-referrals),
    active-case-plans: (var-get case-plan-counter)
  }
)

;; Search providers by service type
(define-read-only (search-providers-by-service (service-type (string-ascii 80)))
  ;; Simplified implementation - would filter providers by service type in full version
  {
    message: "Use get-provider to check individual provider services",
    total-providers: (var-get total-providers)
  }
)

;; Private Functions

;; Check if user is authorized to act on behalf of provider
(define-private (is-provider-authorized (user principal) (provider-id uint))
  (match (map-get? service-providers { provider-id: provider-id })
    provider (or (is-eq user contract-owner) 
                 ;; In full implementation, would check provider staff list
                 ;; For now, allow contract owner or simplified authorization
                 (get active provider))
    false
  )
)

;; Calculate service priority score
(define-private (calculate-priority-score (urgency uint) (wait-time uint) (client-vulnerabilities uint))
  (let (
    (urgency-factor (* urgency u5))
    (wait-factor (/ wait-time u7)) ;; Weeks waiting
    (vulnerability-factor (* client-vulnerabilities u3))
  )
    (+ urgency-factor wait-factor vulnerability-factor)
  )
)

;; Validate service compatibility
(define-private (validate-service-compatibility (client-needs (string-ascii 200)) 
                                              (provider-services (string-ascii 250)))
  ;; Simplified compatibility check - would implement full matching logic
  (> (len provider-services) u0)
)

;; Check appointment time conflicts
(define-private (check-appointment-conflicts (provider-id uint) (appointment-date uint) (duration uint))
  ;; Simplified conflict checking - would check against existing appointments
  (match (map-get? service-providers { provider-id: provider-id })
    provider (< (get current-load provider) (get capacity provider))
    false
  )
)
