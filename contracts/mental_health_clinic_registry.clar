;; title: mental_health_clinic_registry
;; version: 1.0.0
;; summary: Smart contract for Mental Health Clinic Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-DATA u400)

(define-map clinics
  { clinic-id: uint }
  { 
    name: (string-ascii 100),
    address: (string-ascii 200),
    phone: (string-ascii 20),
    owner: principal,
    is-active: bool,
    created-at: uint,
    license-number: (string-ascii 50)
  }
)

(define-map clinic-ratings
  { clinic-id: uint }
  { 
    total-reviews: uint,
    average-rating: uint,
    last-reviewed-at: uint
  }
)

(define-map therapists
  { therapist-id: uint }
  { 
    clinic-id: uint,
    name: (string-ascii 100),
    specialty: (string-ascii 50),
    licensed: bool,
    registration-date: uint
  }
)

(define-data-var clinic-counter uint u0)
(define-data-var therapist-counter uint u0)

(define-public (register-clinic (clinic-name (string-ascii 100)) (address (string-ascii 200)) (phone (string-ascii 20)) (license-number (string-ascii 50)))
  (let 
    (
      (clinic-id (+ (var-get clinic-counter) u1))
    )
    (map-set clinics 
      { clinic-id: clinic-id }
      { 
        name: clinic-name,
        address: address,
        phone: phone,
        owner: tx-sender,
        is-active: true,
        created-at: burn-block-height,
        license-number: license-number
      }
    )
    (var-set clinic-counter clinic-id)
    (ok clinic-id)
  )
)

(define-public (add-therapist (clinic-id uint) (therapist-name (string-ascii 100)) (specialty (string-ascii 50)) (licensed bool))
  (let 
    (
      (clinic (map-get? clinics { clinic-id: clinic-id }))
      (therapist-id (+ (var-get therapist-counter) u1))
    )
    (match clinic
      clinic-data
      (if (is-eq (get owner clinic-data) tx-sender)
        (begin
          (map-set therapists
            { therapist-id: therapist-id }
            { 
              clinic-id: clinic-id,
              name: therapist-name,
              specialty: specialty,
              licensed: licensed,
              registration-date: burn-block-height
            }
          )
          (var-set therapist-counter therapist-id)
          (ok therapist-id)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-clinic-status (clinic-id uint) (is-active bool))
  (let 
    (
      (clinic (map-get? clinics { clinic-id: clinic-id }))
    )
    (match clinic
      clinic-data
      (if (is-eq (get owner clinic-data) tx-sender)
        (begin
          (map-set clinics
            { clinic-id: clinic-id }
            (merge clinic-data { is-active: is-active })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (submit-rating (clinic-id uint) (rating uint))
  (let 
    (
      (clinic (map-get? clinics { clinic-id: clinic-id }))
      (current-rating (map-get? clinic-ratings { clinic-id: clinic-id }))
    )
    (if (and (is-some clinic) (and (>= rating u1) (<= rating u5)))
      (match current-rating
        existing-rating
        (begin
          (map-set clinic-ratings
            { clinic-id: clinic-id }
            { 
              total-reviews: (+ (get total-reviews existing-rating) u1),
              average-rating: rating,
              last-reviewed-at: burn-block-height
            }
          )
          (ok true)
        )
        (begin
          (map-set clinic-ratings
            { clinic-id: clinic-id }
            { 
              total-reviews: u1,
              average-rating: rating,
              last-reviewed-at: burn-block-height
            }
          )
          (ok true)
        )
      )
      (err ERR-INVALID-DATA)
    )
  )
)

(define-read-only (get-clinic-info (clinic-id uint))
  (map-get? clinics { clinic-id: clinic-id })
)

(define-read-only (get-clinic-rating (clinic-id uint))
  (map-get? clinic-ratings { clinic-id: clinic-id })
)

(define-read-only (get-therapist-info (therapist-id uint))
  (map-get? therapists { therapist-id: therapist-id })
)
