;; Service Worker Registry Smart Contract
;; A blockchain-based registry for housemaids and service workers with work history, background checks, and employer reviews

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-not-authorized-verifier (err u105))
(define-constant err-invalid-rating (err u106))
(define-constant err-employment-not-found (err u107))
(define-constant err-worker-not-found (err u108))
(define-constant err-already-reviewed (err u109))
(define-constant err-cannot-review-self (err u110))

;; Data Variables
(define-data-var worker-count uint u0)
(define-data-var employment-count uint u0)
(define-data-var review-count uint u0)
(define-data-var verification-count uint u0)

;; Data Maps

;; Worker profiles
(define-map workers
  principal
  {
    full-name: (string-ascii 100),
    specialization: (string-ascii 100),
    years-experience: uint,
    certifications: (string-ascii 200),
    is-available: bool,
    is-active: bool,
    total-jobs: uint,
    average-rating: uint,
    registration-block: uint,
    profile-visible: bool
  }
)

;; Employment records
(define-map employment-records
  uint
  {
    worker: principal,
    employer: principal,
    job-title: (string-ascii 100),
    job-description: (string-ascii 300),
    start-date: uint,
    end-date: uint,
    is-active: bool,
    location: (string-ascii 100),
    salary-range: (string-ascii 50),
    created-block: uint
  }
)

;; Worker employment history index
(define-map worker-employment-index
  { worker: principal, employment-id: uint }
  bool
)

;; Background verification checks
(define-map background-checks
  uint
  {
    worker: principal,
    verifier: principal,
    verification-type: (string-ascii 50),
    status: (string-ascii 20),
    details: (string-ascii 300),
    verification-date: uint,
    expiry-date: uint,
    is-valid: bool
  }
)

;; Worker verification index
(define-map worker-verification-index
  { worker: principal, verification-id: uint }
  bool
)

;; Employer reviews
(define-map reviews
  uint
  {
    worker: principal,
    employer: principal,
    employment-id: uint,
    rating: uint,
    review-text: (string-ascii 500),
    professionalism-rating: uint,
    reliability-rating: uint,
    quality-rating: uint,
    review-date: uint
  }
)

;; Review index by employment
(define-map employment-review-index
  uint
  bool
)

;; Worker review index
(define-map worker-review-index
  { worker: principal, review-id: uint }
  bool
)

;; Authorized background verification agencies
(define-map authorized-verifiers
  principal
  {
    agency-name: (string-ascii 100),
    license-number: (string-ascii 50),
    is-active: bool,
    authorization-date: uint
  }
)

;; Read-only functions

(define-read-only (get-worker-profile (worker principal))
  (ok (map-get? workers worker))
)

(define-read-only (get-employment-record (employment-id uint))
  (ok (map-get? employment-records employment-id))
)

(define-read-only (get-background-check (verification-id uint))
  (ok (map-get? background-checks verification-id))
)

(define-read-only (get-review (review-id uint))
  (ok (map-get? reviews review-id))
)

(define-read-only (get-worker-count)
  (ok (var-get worker-count))
)

(define-read-only (get-employment-count)
  (ok (var-get employment-count))
)

(define-read-only (get-review-count)
  (ok (var-get review-count))
)

(define-read-only (get-verification-count)
  (ok (var-get verification-count))
)

(define-read-only (is-authorized-verifier (verifier principal))
  (ok (is-some (map-get? authorized-verifiers verifier)))
)

(define-read-only (get-verifier-info (verifier principal))
  (ok (map-get? authorized-verifiers verifier))
)

(define-read-only (check-worker-employment (worker principal) (employment-id uint))
  (ok (default-to false (map-get? worker-employment-index { worker: worker, employment-id: employment-id })))
)

(define-read-only (check-worker-verification (worker principal) (verification-id uint))
  (ok (default-to false (map-get? worker-verification-index { worker: worker, verification-id: verification-id })))
)

(define-read-only (check-employment-reviewed (employment-id uint))
  (ok (default-to false (map-get? employment-review-index employment-id)))
)

(define-read-only (check-worker-review (worker principal) (review-id uint))
  (ok (default-to false (map-get? worker-review-index { worker: worker, review-id: review-id })))
)

;; Public functions

;; Register a new worker profile
(define-public (register-worker 
    (full-name (string-ascii 100))
    (specialization (string-ascii 100))
    (years-experience uint)
    (certifications (string-ascii 200))
  )
  (let
    (
      (worker tx-sender)
    )
    (asserts! (is-none (map-get? workers worker)) err-already-exists)
    (asserts! (> (len full-name) u0) err-invalid-input)
    (asserts! (> (len specialization) u0) err-invalid-input)
    
    (map-set workers worker
      {
        full-name: full-name,
        specialization: specialization,
        years-experience: years-experience,
        certifications: certifications,
        is-available: true,
        is-active: true,
        total-jobs: u0,
        average-rating: u0,
        registration-block: stacks-block-height,
        profile-visible: true
      }
    )
    (var-set worker-count (+ (var-get worker-count) u1))
    (ok true)
  )
)

;; Update worker profile
(define-public (update-worker-profile
    (specialization (string-ascii 100))
    (years-experience uint)
    (certifications (string-ascii 200))
    (is-available bool)
  )
  (let
    (
      (worker tx-sender)
      (existing-profile (unwrap! (map-get? workers worker) err-worker-not-found))
    )
    (map-set workers worker
      (merge existing-profile
        {
          specialization: specialization,
          years-experience: years-experience,
          certifications: certifications,
          is-available: is-available
        }
      )
    )
    (ok true)
  )
)

;; Toggle worker profile visibility
(define-public (toggle-profile-visibility)
  (let
    (
      (worker tx-sender)
      (existing-profile (unwrap! (map-get? workers worker) err-worker-not-found))
    )
    (map-set workers worker
      (merge existing-profile
        {
          profile-visible: (not (get profile-visible existing-profile))
        }
      )
    )
    (ok true)
  )
)

;; Deactivate worker profile
(define-public (deactivate-worker-profile)
  (let
    (
      (worker tx-sender)
      (existing-profile (unwrap! (map-get? workers worker) err-worker-not-found))
    )
    (map-set workers worker
      (merge existing-profile
        {
          is-active: false,
          is-available: false
        }
      )
    )
    (ok true)
  )
)

;; Add employment record
(define-public (add-employment-record
    (worker principal)
    (job-title (string-ascii 100))
    (job-description (string-ascii 300))
    (start-date uint)
    (end-date uint)
    (location (string-ascii 100))
    (salary-range (string-ascii 50))
  )
  (let
    (
      (employer tx-sender)
      (employment-id (+ (var-get employment-count) u1))
      (worker-profile (unwrap! (map-get? workers worker) err-worker-not-found))
    )
    (asserts! (not (is-eq employer worker)) err-cannot-review-self)
    (asserts! (> (len job-title) u0) err-invalid-input)
    (asserts! (< start-date end-date) err-invalid-input)
    
    (map-set employment-records employment-id
      {
        worker: worker,
        employer: employer,
        job-title: job-title,
        job-description: job-description,
        start-date: start-date,
        end-date: end-date,
        is-active: (>= stacks-block-height end-date),
        location: location,
        salary-range: salary-range,
        created-block: stacks-block-height
      }
    )
    
    (map-set worker-employment-index { worker: worker, employment-id: employment-id } true)
    
    (map-set workers worker
      (merge worker-profile
        {
          total-jobs: (+ (get total-jobs worker-profile) u1)
        }
      )
    )
    
    (var-set employment-count employment-id)
    (ok employment-id)
  )
)

;; End employment (mark as completed)
(define-public (end-employment (employment-id uint))
  (let
    (
      (employment (unwrap! (map-get? employment-records employment-id) err-employment-not-found))
    )
    (asserts! (is-eq tx-sender (get employer employment)) err-unauthorized)
    
    (map-set employment-records employment-id
      (merge employment
        {
          is-active: false,
          end-date: stacks-block-height
        }
      )
    )
    (ok true)
  )
)

;; Add employer review
(define-public (add-review
    (worker principal)
    (employment-id uint)
    (rating uint)
    (review-text (string-ascii 500))
    (professionalism-rating uint)
    (reliability-rating uint)
    (quality-rating uint)
  )
  (let
    (
      (employer tx-sender)
      (review-id (+ (var-get review-count) u1))
      (employment (unwrap! (map-get? employment-records employment-id) err-employment-not-found))
      (worker-profile (unwrap! (map-get? workers worker) err-worker-not-found))
      (already-reviewed (default-to false (map-get? employment-review-index employment-id)))
    )
    (asserts! (is-eq employer (get employer employment)) err-unauthorized)
    (asserts! (is-eq worker (get worker employment)) err-unauthorized)
    (asserts! (not already-reviewed) err-already-reviewed)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    (asserts! (and (>= professionalism-rating u1) (<= professionalism-rating u5)) err-invalid-rating)
    (asserts! (and (>= reliability-rating u1) (<= reliability-rating u5)) err-invalid-rating)
    (asserts! (and (>= quality-rating u1) (<= quality-rating u5)) err-invalid-rating)
    
    (map-set reviews review-id
      {
        worker: worker,
        employer: employer,
        employment-id: employment-id,
        rating: rating,
        review-text: review-text,
        professionalism-rating: professionalism-rating,
        reliability-rating: reliability-rating,
        quality-rating: quality-rating,
        review-date: stacks-block-height
      }
    )
    
    (map-set employment-review-index employment-id true)
    (map-set worker-review-index { worker: worker, review-id: review-id } true)
    
    ;; Update worker average rating
    (let
      (
        (total-jobs (get total-jobs worker-profile))
        (current-avg (get average-rating worker-profile))
        (new-avg (if (is-eq current-avg u0)
                    rating
                    (/ (+ (* current-avg (- total-jobs u1)) rating) total-jobs)))
      )
      (map-set workers worker
        (merge worker-profile
          {
            average-rating: new-avg
          }
        )
      )
    )
    
    (var-set review-count review-id)
    (ok review-id)
  )
)

;; Add background verification (only authorized verifiers)
(define-public (add-background-verification
    (worker principal)
    (verification-type (string-ascii 50))
    (status (string-ascii 20))
    (details (string-ascii 300))
    (expiry-date uint)
  )
  (let
    (
      (verifier tx-sender)
      (verification-id (+ (var-get verification-count) u1))
      (verifier-info (unwrap! (map-get? authorized-verifiers verifier) err-not-authorized-verifier))
    )
    (asserts! (get is-active verifier-info) err-not-authorized-verifier)
    (asserts! (is-some (map-get? workers worker)) err-worker-not-found)
    (asserts! (> (len verification-type) u0) err-invalid-input)
    (asserts! (> expiry-date stacks-block-height) err-invalid-input)
    
    (map-set background-checks verification-id
      {
        worker: worker,
        verifier: verifier,
        verification-type: verification-type,
        status: status,
        details: details,
        verification-date: stacks-block-height,
        expiry-date: expiry-date,
        is-valid: true
      }
    )
    
    (map-set worker-verification-index { worker: worker, verification-id: verification-id } true)
    (var-set verification-count verification-id)
    (ok verification-id)
  )
)

;; Revoke background verification
(define-public (revoke-verification (verification-id uint))
  (let
    (
      (verification (unwrap! (map-get? background-checks verification-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get verifier verification)) err-unauthorized)
    
    (map-set background-checks verification-id
      (merge verification
        {
          is-valid: false
        }
      )
    )
    (ok true)
  )
)

;; Authorize background verification agency (owner only)
(define-public (authorize-verifier
    (verifier principal)
    (agency-name (string-ascii 100))
    (license-number (string-ascii 50))
  )
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? authorized-verifiers verifier)) err-already-exists)
    (asserts! (> (len agency-name) u0) err-invalid-input)
    (asserts! (> (len license-number) u0) err-invalid-input)
    
    (map-set authorized-verifiers verifier
      {
        agency-name: agency-name,
        license-number: license-number,
        is-active: true,
        authorization-date: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Deauthorize background verification agency (owner only)
(define-public (deauthorize-verifier (verifier principal))
  (let
    (
      (verifier-info (unwrap! (map-get? authorized-verifiers verifier) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set authorized-verifiers verifier
      (merge verifier-info
        {
          is-active: false
        }
      )
    )
    (ok true)
  )
)

;; title: service-worker-registry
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

