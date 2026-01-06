;; Service Worker Registry Smart Contract
;; A blockchain-verified registry for housemaids and service workers
;; with background checks and employment history

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-rating (err u104))
(define-constant err-invalid-input (err u105))
(define-constant err-not-authorized-verifier (err u106))
(define-constant err-worker-not-found (err u107))
(define-constant err-employment-not-found (err u108))
(define-constant err-invalid-dates (err u109))
(define-constant err-already-rated (err u110))
(define-constant err-cannot-rate-self (err u111))
(define-constant err-employment-active (err u112))

;; Data Variables
(define-data-var worker-count uint u0)
(define-data-var employment-record-count uint u0)
(define-data-var background-check-count uint u0)
(define-data-var rating-count uint u0)

;; Data Maps

;; Worker Profile Storage
(define-map workers
  principal
  {
    full-name: (string-ascii 100),
    contact-info: (string-ascii 200),
    specialization: (string-ascii 100),
    years-experience: uint,
    date-registered: uint,
    is-active: bool,
    verification-status: (string-ascii 20),
    total-jobs-completed: uint,
    average-rating: uint,
    certifications: (string-ascii 300),
    profile-hash: (string-ascii 64)
  }
)

;; Background Check Records
(define-map background-checks
  uint
  {
    worker: principal,
    verifier: principal,
    check-type: (string-ascii 50),
    result: (string-ascii 20),
    details: (string-ascii 500),
    check-date: uint,
    expiry-date: uint,
    verification-hash: (string-ascii 64),
    status: (string-ascii 20)
  }
)

;; Employment History Records
(define-map employment-records
  uint
  {
    worker: principal,
    employer: principal,
    job-title: (string-ascii 100),
    job-description: (string-ascii 500),
    start-date: uint,
    end-date: (optional uint),
    employment-type: (string-ascii 50),
    location: (string-ascii 200),
    is-active: bool,
    salary-range: (string-ascii 50),
    reason-for-leaving: (optional (string-ascii 200))
  }
)

;; Ratings and Reviews
(define-map ratings
  uint
  {
    worker: principal,
    employer: principal,
    employment-id: uint,
    rating-score: uint,
    review-text: (string-ascii 1000),
    review-date: uint,
    reliability-score: uint,
    professionalism-score: uint,
    quality-score: uint,
    would-rehire: bool
  }
)

;; Worker-specific background check index
(define-map worker-background-checks
  { worker: principal, check-id: uint }
  bool
)

;; Worker-specific employment record index
(define-map worker-employment-records
  { worker: principal, record-id: uint }
  bool
)

;; Authorized verifiers (background check agencies)
(define-map authorized-verifiers
  principal
  {
    agency-name: (string-ascii 200),
    license-number: (string-ascii 100),
    authorized-date: uint,
    is-active: bool,
    total-checks-performed: uint
  }
)

;; Worker reputation scores
(define-map reputation-scores
  principal
  {
    total-ratings: uint,
    sum-ratings: uint,
    total-completed-jobs: uint,
    verified-checks: uint,
    last-updated: uint
  }
)

;; Public Functions

;; Register a new service worker
(define-public (register-worker
  (full-name (string-ascii 100))
  (contact-info (string-ascii 200))
  (specialization (string-ascii 100))
  (years-experience uint)
  (certifications (string-ascii 300))
  (profile-hash (string-ascii 64)))
  (let
    (
      (worker-address tx-sender)
    )
    (asserts! (is-none (map-get? workers worker-address)) err-already-exists)
    (asserts! (> (len full-name) u0) err-invalid-input)
    (asserts! (> (len specialization) u0) err-invalid-input)
    
    (map-set workers
      worker-address
      {
        full-name: full-name,
        contact-info: contact-info,
        specialization: specialization,
        years-experience: years-experience,
        date-registered: stacks-block-height,
        is-active: true,
        verification-status: "pending",
        total-jobs-completed: u0,
        average-rating: u0,
        certifications: certifications,
        profile-hash: profile-hash
      }
    )
    
    (map-set reputation-scores
      worker-address
      {
        total-ratings: u0,
        sum-ratings: u0,
        total-completed-jobs: u0,
        verified-checks: u0,
        last-updated: stacks-block-height
      }
    )
    
    (var-set worker-count (+ (var-get worker-count) u1))
    (ok true)
  )
)

;; Update worker profile
(define-public (update-worker-profile
  (contact-info (string-ascii 200))
  (specialization (string-ascii 100))
  (years-experience uint)
  (certifications (string-ascii 300))
  (is-active bool))
  (let
    (
      (worker-address tx-sender)
      (existing-profile (unwrap! (map-get? workers worker-address) err-worker-not-found))
    )
    (map-set workers
      worker-address
      (merge existing-profile {
        contact-info: contact-info,
        specialization: specialization,
        years-experience: years-experience,
        certifications: certifications,
        is-active: is-active
      })
    )
    (ok true)
  )
)

;; Submit background check (only authorized verifiers)
(define-public (submit-background-check
  (worker principal)
  (check-type (string-ascii 50))
  (result (string-ascii 20))
  (details (string-ascii 500))
  (expiry-date uint)
  (verification-hash (string-ascii 64)))
  (let
    (
      (check-id (var-get background-check-count))
      (verifier tx-sender)
      (verifier-info (unwrap! (map-get? authorized-verifiers verifier) err-not-authorized-verifier))
    )
    (asserts! (get is-active verifier-info) err-unauthorized)
    (asserts! (is-some (map-get? workers worker)) err-worker-not-found)
    (asserts! (> expiry-date stacks-block-height) err-invalid-dates)
    
    (map-set background-checks
      check-id
      {
        worker: worker,
        verifier: verifier,
        check-type: check-type,
        result: result,
        details: details,
        check-date: stacks-block-height,
        expiry-date: expiry-date,
        verification-hash: verification-hash,
        status: "active"
      }
    )
    
    (map-set worker-background-checks
      { worker: worker, check-id: check-id }
      true
    )
    
    ;; Update verifier stats
    (map-set authorized-verifiers
      verifier
      (merge verifier-info {
        total-checks-performed: (+ (get total-checks-performed verifier-info) u1)
      })
    )
    
    ;; Update worker verification count
    (let
      (
        (rep-score (default-to
          { total-ratings: u0, sum-ratings: u0, total-completed-jobs: u0, verified-checks: u0, last-updated: stacks-block-height }
          (map-get? reputation-scores worker)
        ))
      )
      (map-set reputation-scores
        worker
        (merge rep-score {
          verified-checks: (+ (get verified-checks rep-score) u1),
          last-updated: stacks-block-height
        })
      )
    )
    
    (var-set background-check-count (+ check-id u1))
    (ok check-id)
  )
)

;; Create employment record
(define-public (create-employment-record
  (worker principal)
  (job-title (string-ascii 100))
  (job-description (string-ascii 500))
  (start-date uint)
  (employment-type (string-ascii 50))
  (location (string-ascii 200))
  (salary-range (string-ascii 50)))
  (let
    (
      (record-id (var-get employment-record-count))
      (employer tx-sender)
    )
    (asserts! (is-some (map-get? workers worker)) err-worker-not-found)
    (asserts! (not (is-eq employer worker)) err-cannot-rate-self)
    (asserts! (> (len job-title) u0) err-invalid-input)
    
    (map-set employment-records
      record-id
      {
        worker: worker,
        employer: employer,
        job-title: job-title,
        job-description: job-description,
        start-date: start-date,
        end-date: none,
        employment-type: employment-type,
        location: location,
        is-active: true,
        salary-range: salary-range,
        reason-for-leaving: none
      }
    )
    
    (map-set worker-employment-records
      { worker: worker, record-id: record-id }
      true
    )
    
    (var-set employment-record-count (+ record-id u1))
    (ok record-id)
  )
)

;; Complete employment record
(define-public (complete-employment-record
  (record-id uint)
  (end-date uint)
  (reason-for-leaving (string-ascii 200)))
  (let
    (
      (employment (unwrap! (map-get? employment-records record-id) err-employment-not-found))
      (employer tx-sender)
    )
    (asserts! (is-eq (get employer employment) employer) err-unauthorized)
    (asserts! (get is-active employment) err-invalid-input)
    (asserts! (>= end-date (get start-date employment)) err-invalid-dates)
    
    (map-set employment-records
      record-id
      (merge employment {
        end-date: (some end-date),
        is-active: false,
        reason-for-leaving: (some reason-for-leaving)
      })
    )
    
    ;; Update worker's completed jobs count
    (let
      (
        (worker-profile (unwrap! (map-get? workers (get worker employment)) err-worker-not-found))
      )
      (map-set workers
        (get worker employment)
        (merge worker-profile {
          total-jobs-completed: (+ (get total-jobs-completed worker-profile) u1)
        })
      )
    )
    
    (ok true)
  )
)

;; Submit rating and review
(define-public (submit-rating
  (worker principal)
  (employment-id uint)
  (rating-score uint)
  (review-text (string-ascii 1000))
  (reliability-score uint)
  (professionalism-score uint)
  (quality-score uint)
  (would-rehire bool))
  (let
    (
      (rating-id (var-get rating-count))
      (employer tx-sender)
      (employment (unwrap! (map-get? employment-records employment-id) err-employment-not-found))
    )
    (asserts! (is-eq (get employer employment) employer) err-unauthorized)
    (asserts! (is-eq (get worker employment) worker) err-invalid-input)
    (asserts! (and (>= rating-score u1) (<= rating-score u5)) err-invalid-rating)
    (asserts! (and (>= reliability-score u1) (<= reliability-score u5)) err-invalid-rating)
    (asserts! (and (>= professionalism-score u1) (<= professionalism-score u5)) err-invalid-rating)
    (asserts! (and (>= quality-score u1) (<= quality-score u5)) err-invalid-rating)
    (asserts! (not (get is-active employment)) err-employment-active)
    
    (map-set ratings
      rating-id
      {
        worker: worker,
        employer: employer,
        employment-id: employment-id,
        rating-score: rating-score,
        review-text: review-text,
        review-date: stacks-block-height,
        reliability-score: reliability-score,
        professionalism-score: professionalism-score,
        quality-score: quality-score,
        would-rehire: would-rehire
      }
    )
    
    ;; Update reputation scores
    (let
      (
        (rep-score (unwrap! (map-get? reputation-scores worker) err-worker-not-found))
        (new-total-ratings (+ (get total-ratings rep-score) u1))
        (new-sum-ratings (+ (get sum-ratings rep-score) rating-score))
        (new-avg (/ new-sum-ratings new-total-ratings))
      )
      (map-set reputation-scores
        worker
        (merge rep-score {
          total-ratings: new-total-ratings,
          sum-ratings: new-sum-ratings,
          last-updated: stacks-block-height
        })
      )
      
      ;; Update worker profile with new average
      (let
        (
          (worker-profile (unwrap! (map-get? workers worker) err-worker-not-found))
        )
        (map-set workers
          worker
          (merge worker-profile {
            average-rating: new-avg
          })
        )
      )
    )
    
    (var-set rating-count (+ rating-id u1))
    (ok rating-id)
  )
)

;; Authorize a background check verifier (owner only)
(define-public (authorize-verifier
  (verifier principal)
  (agency-name (string-ascii 200))
  (license-number (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? authorized-verifiers verifier)) err-already-exists)
    
    (map-set authorized-verifiers
      verifier
      {
        agency-name: agency-name,
        license-number: license-number,
        authorized-date: stacks-block-height,
        is-active: true,
        total-checks-performed: u0
      }
    )
    (ok true)
  )
)

;; Revoke verifier authorization (owner only)
(define-public (revoke-verifier (verifier principal))
  (let
    (
      (verifier-info (unwrap! (map-get? authorized-verifiers verifier) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set authorized-verifiers
      verifier
      (merge verifier-info { is-active: false })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get worker profile
(define-read-only (get-worker-profile (worker principal))
  (ok (map-get? workers worker))
)

;; Get background check by ID
(define-read-only (get-background-check (check-id uint))
  (ok (map-get? background-checks check-id))
)

;; Get employment record by ID
(define-read-only (get-employment-record (record-id uint))
  (ok (map-get? employment-records record-id))
)

;; Get rating by ID
(define-read-only (get-rating (rating-id uint))
  (ok (map-get? ratings rating-id))
)

;; Get worker reputation score
(define-read-only (get-reputation-score (worker principal))
  (ok (map-get? reputation-scores worker))
)

;; Check if verifier is authorized
(define-read-only (is-authorized-verifier (verifier principal))
  (match (map-get? authorized-verifiers verifier)
    verifier-info (ok (get is-active verifier-info))
    (ok false)
  )
)

;; Get verifier info
(define-read-only (get-verifier-info (verifier principal))
  (ok (map-get? authorized-verifiers verifier))
)

;; Get total worker count
(define-read-only (get-worker-count)
  (ok (var-get worker-count))
)

;; Get total employment records
(define-read-only (get-employment-record-count)
  (ok (var-get employment-record-count))
)

;; Get total background checks
(define-read-only (get-background-check-count)
  (ok (var-get background-check-count))
)

;; Get total ratings
(define-read-only (get-rating-count)
  (ok (var-get rating-count))
)

;; Check if worker has specific background check
(define-read-only (has-background-check (worker principal) (check-id uint))
  (ok (default-to false (map-get? worker-background-checks { worker: worker, check-id: check-id })))
)

;; Check if worker has specific employment record
(define-read-only (has-employment-record (worker principal) (record-id uint))
  (ok (default-to false (map-get? worker-employment-records { worker: worker, record-id: record-id })))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: service-registry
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

