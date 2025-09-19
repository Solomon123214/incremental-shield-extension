;; =========================================================
;; INCREMENTAL SHIELD EXTENSION
;; =========================================================
;; An innovative decentralized system for community-driven
;; validation and preservation of astronomical observations,
;; leveraging blockchain technology for transparent and
;; immutable scientific record-keeping.
;; =========================================================

;; =========================================================
;; Error Constants
;; =========================================================
(define-constant ERR-UNAUTHORIZED u200)
(define-constant ERR-DUPLICATE-ENTRY u201)
(define-constant ERR-VALIDATION-FAILED u202)
(define-constant ERR-INSUFFICIENT-PERMISSIONS u203)
(define-constant ERR-RECORD-NOT-FOUND u204)
(define-constant ERR-LIMIT-EXCEEDED u205)
(define-constant ERR-INVALID-INPUT u206)

;; =========================================================
;; Data Maps and Variables
;; =========================================================
(define-map observer-profiles
  { address: principal }
  {
    username: (string-utf8 50),
    registration-timestamp: uint,
    total-observations: uint,
    verified-observation-count: uint,
  }
)

(define-map celestial-observations
  { observation-id: uint }
  {
    observer: principal,
    cosmic-target: (string-utf8 100),
    observation-type: (string-utf8 50),
    spatial-coordinates: {
      right-ascension: (string-utf8 20),
      declination: (string-utf8 20),
    },
    recorded-at: uint,
    observation-context: {
      location: (string-utf8 100),
      atmospheric-conditions: (string-utf8 50),
      environmental-data: (string-utf8 100),
    },
    observational-equipment: (string-utf8 200),
    research-notes: (string-utf8 500),
    evidence-reference: (optional (buff 32)),
    verification-count: uint,
  }
)

(define-map observation-verifications
  {
    observation-id: uint,
    verifier: principal,
  }
  { is-validated: bool }
)

(define-map achievement-badges
  { badge-id: uint }
  {
    badge-name: (string-utf8 50),
    badge-description: (string-utf8 200),
    badge-criteria: (string-utf8 200),
    badge-rarity: (string-utf8 20),
  }
)

(define-map observer-badge-collection
  {
    observer: principal,
    badge-id: uint,
  }
  {
    earned-timestamp: uint,
    linked-observation: (optional uint),
  }
)

(define-map observation-type-progress
  {
    observer: principal,
    observation-category: (string-utf8 50),
  }
  { category-count: uint }
)

(define-data-var next-observation-identifier uint u1)
(define-data-var next-badge-identifier uint u1)

;; =========================================================
;; Private Functions
;; =========================================================
(define-private (compute-observer-observation-count (observer principal))
  (default-to u0
    (get total-observations (map-get? observer-profiles { address: observer }))
  )
)

(define-private (compute-verification-count (observer principal))
  (default-to u0
    (get verified-observation-count (map-get? observer-profiles { address: observer }))
  )
)

(define-private (update-observation-type-count
    (observer principal)
    (observation-category (string-utf8 50))
  )
  (let ((current-category-entry 
          (map-get? observation-type-progress {
            observer: observer,
            observation-category: observation-category,
          })))
    (match current-category-entry
      existing-entry 
      (map-set observation-type-progress {
        observer: observer,
        observation-category: observation-category,
      } { category-count: (+ (get category-count existing-entry) u1) })
      
      (map-set observation-type-progress {
        observer: observer,
        observation-category: observation-category,
      } { category-count: u1 })
    )
  )
)

(define-private (validate-badge-eligibility
    (observer principal)
    (badge-id uint)
  )
  (is-some (map-get? observer-badge-collection {
    observer: observer,
    badge-id: badge-id,
  }))
)

(define-private (award-achievement-badge
    (observer principal)
    (badge-id uint)
    (linked-observation (optional uint))
  )
  (if (validate-badge-eligibility observer badge-id)
    false
    (map-set observer-badge-collection {
      observer: observer,
      badge-id: badge-id,
    } {
      earned-timestamp: block-height,
      linked-observation: linked-observation,
    })
  )
)

;; =========================================================
;; Read-Only Functions
;; =========================================================
(define-read-only (fetch-observer-profile (address principal))
  (map-get? observer-profiles { address: address })
)

(define-read-only (retrieve-observation-details (id uint))
  (map-get? celestial-observations { observation-id: id })
)

(define-read-only (check-observation-verification
    (observation-id uint)
    (verifier principal)
  )
  (default-to false
    (get is-validated
      (map-get? observation-verifications {
        observation-id: observation-id,
        verifier: verifier,
      })
    )
  )
)

;; =========================================================
;; Public Functions
;; =========================================================
(define-public (register-observer (username (string-utf8 50)))
  (let ((sender tx-sender))
    (asserts! (> (len username) u0) (err ERR-INVALID-INPUT))
    (map-set observer-profiles { address: sender } {
      username: username,
      registration-timestamp: block-height,
      total-observations: u0,
      verified-observation-count: u0,
    })
    (ok true)
  )
)

(define-public (record-cosmic-observation
    (cosmic-target (string-utf8 100))
    (observation-type (string-utf8 50))
    (right-ascension (string-utf8 20))
    (declination (string-utf8 20))
    (location (string-utf8 100))
    (atmospheric-conditions (string-utf8 50))
    (environmental-data (string-utf8 100))
    (observational-equipment (string-utf8 200))
    (research-notes (string-utf8 500))
    (evidence-reference (optional (buff 32)))
  )
  (let (
      (sender tx-sender)
      (observation-id (var-get next-observation-identifier))
    )
    (asserts! 
      (and 
        (> (len cosmic-target) u0) 
        (> (len observation-type) u0)
      )
      (err ERR-INVALID-INPUT)
    )
    
    (map-set celestial-observations { observation-id: observation-id } {
      observer: sender,
      cosmic-target: cosmic-target,
      observation-type: observation-type,
      spatial-coordinates: {
        right-ascension: right-ascension,
        declination: declination,
      },
      recorded-at: block-height,
      observation-context: {
        location: location,
        atmospheric-conditions: atmospheric-conditions,
        environmental-data: environmental-data,
      },
      observational-equipment: observational-equipment,
      research-notes: research-notes,
      evidence-reference: evidence-reference,
      verification-count: u0,
    })
    
    (update-observation-type-count sender observation-type)
    
    (var-set next-observation-identifier (+ observation-id u1))
    (ok observation-id)
  )
)

(define-public (validate-observation (observation-id uint))
  (let (
      (sender tx-sender)
      (observation (map-get? celestial-observations { observation-id: observation-id }))
    )
    (asserts! (is-some observation) (err ERR-RECORD-NOT-FOUND))
    
    (let ((unwrapped-observation (unwrap! observation (err ERR-RECORD-NOT-FOUND))))
      (asserts! 
        (not (is-eq sender (get observer unwrapped-observation)))
        (err ERR-INSUFFICIENT-PERMISSIONS)
      )
      
      (asserts! 
        (not (check-observation-verification observation-id sender))
        (err ERR-DUPLICATE-ENTRY)
      )
      
      (map-set observation-verifications {
        observation-id: observation-id,
        verifier: sender,
      } { is-validated: true })
      
      (map-set celestial-observations { observation-id: observation-id }
        (merge unwrapped-observation { 
          verification-count: (+ (get verification-count unwrapped-observation) u1) 
        })
      )
      
      (ok true)
    )
  )
)
)