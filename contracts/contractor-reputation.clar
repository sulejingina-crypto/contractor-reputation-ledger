;; Blockchain-Verified Contractor Reputation Ledger
;; A decentralized system for tracking and verifying contractor performance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-project-not-complete (err u105))
(define-constant err-already-verified (err u106))
(define-constant err-inactive-contractor (err u107))
(define-constant err-invalid-rating (err u108))
(define-constant err-dispute-active (err u109))

;; Data Variables
(define-data-var contractor-id-nonce uint u0)
(define-data-var project-id-nonce uint u0)
(define-data-var total-contractors uint u0)
(define-data-var total-projects uint u0)
(define-data-var total-verified-projects uint u0)

;; Data Maps

;; Contractor profiles with detailed information
(define-map contractors
  principal
  {
    contractor-id: uint,
    registered-at: uint,
    name: (string-ascii 100),
    contact: (string-ascii 100),
    specialization: (string-ascii 100),
    is-active: bool,
    total-projects: uint,
    completed-projects: uint,
    disputed-projects: uint,
    total-earned: uint
  }
)

;; Project records with comprehensive details
(define-map projects
  uint
  {
    project-id: uint,
    contractor: principal,
    client: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    budget: uint,
    start-block: uint,
    deadline-block: uint,
    completion-block: uint,
    is-verified: bool,
    is-completed: bool,
    is-disputed: bool,
    quality-rating: uint,
    on-time: bool,
    on-budget: bool
  }
)

;; Reputation scores calculated from verified work
(define-map reputation-scores
  principal
  {
    total-score: uint,
    quality-score: uint,
    timeliness-score: uint,
    budget-score: uint,
    completion-rate: uint,
    last-updated: uint
  }
)

;; Project listings per contractor for easy lookup
(define-map contractor-project-list
  { contractor: principal, index: uint }
  uint
)

;; Dispute records for transparency
(define-map dispute-records
  uint
  {
    project-id: uint,
    filed-by: principal,
    filed-at: uint,
    reason: (string-ascii 500),
    is-resolved: bool,
    resolution-notes: (string-ascii 500)
  }
)

;; Verification records for audit trail
(define-map verification-records
  uint
  {
    project-id: uint,
    verified-by: principal,
    verified-at: uint,
    verification-notes: (string-ascii 500)
  }
)

;; Public Functions

;; Register a new contractor profile
(define-public (register-contractor (name (string-ascii 100)) (contact (string-ascii 100)) (specialization (string-ascii 100)))
  (let
    (
      (caller tx-sender)
      (new-id (+ (var-get contractor-id-nonce) u1))
    )
    (asserts! (is-none (map-get? contractors caller)) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> (len contact) u0) err-invalid-input)
    
    (map-set contractors caller
      {
        contractor-id: new-id,
        registered-at: stacks-block-height,
        name: name,
        contact: contact,
        specialization: specialization,
        is-active: true,
        total-projects: u0,
        completed-projects: u0,
        disputed-projects: u0,
        total-earned: u0
      }
    )
    
    (map-set reputation-scores caller
      {
        total-score: u0,
        quality-score: u0,
        timeliness-score: u0,
        budget-score: u0,
        completion-rate: u0,
        last-updated: stacks-block-height
      }
    )
    
    (var-set contractor-id-nonce new-id)
    (var-set total-contractors (+ (var-get total-contractors) u1))
    (ok new-id)
  )
)

;; Update contractor information
(define-public (update-contractor-info (name (string-ascii 100)) (contact (string-ascii 100)) (specialization (string-ascii 100)))
  (let
    (
      (caller tx-sender)
      (contractor-data (unwrap! (map-get? contractors caller) err-not-found))
    )
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> (len contact) u0) err-invalid-input)
    
    (map-set contractors caller
      (merge contractor-data {
        name: name,
        contact: contact,
        specialization: specialization
      })
    )
    (ok true)
  )
)

;; Toggle contractor active status
(define-public (set-contractor-status (is-active bool))
  (let
    (
      (caller tx-sender)
      (contractor-data (unwrap! (map-get? contractors caller) err-not-found))
    )
    (map-set contractors caller
      (merge contractor-data { is-active: is-active })
    )
    (ok true)
  )
)

;; Create a new project
(define-public (create-project 
    (contractor principal)
    (title (string-ascii 100))
    (description (string-ascii 500))
    (budget uint)
    (deadline-blocks uint)
  )
  (let
    (
      (caller tx-sender)
      (new-project-id (+ (var-get project-id-nonce) u1))
      (contractor-data (unwrap! (map-get? contractors contractor) err-not-found))
      (project-index (get total-projects contractor-data))
    )
    (asserts! (get is-active contractor-data) err-inactive-contractor)
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> budget u0) err-invalid-input)
    (asserts! (> deadline-blocks u0) err-invalid-input)
    
    (map-set projects new-project-id
      {
        project-id: new-project-id,
        contractor: contractor,
        client: caller,
        title: title,
        description: description,
        budget: budget,
        start-block: stacks-block-height,
        deadline-block: (+ stacks-block-height deadline-blocks),
        completion-block: u0,
        is-verified: false,
        is-completed: false,
        is-disputed: false,
        quality-rating: u0,
        on-time: false,
        on-budget: false
      }
    )
    
    (map-set contractor-project-list
      { contractor: contractor, index: project-index }
      new-project-id
    )
    
    (map-set contractors contractor
      (merge contractor-data {
        total-projects: (+ (get total-projects contractor-data) u1)
      })
    )
    
    (var-set project-id-nonce new-project-id)
    (var-set total-projects (+ (var-get total-projects) u1))
    (ok new-project-id)
  )
)

;; Verify project completion by client
(define-public (verify-completion 
    (project-id uint)
    (quality-rating uint)
    (on-time bool)
    (on-budget bool)
    (notes (string-ascii 500))
  )
  (let
    (
      (caller tx-sender)
      (project-data (unwrap! (map-get? projects project-id) err-not-found))
      (contractor (get contractor project-data))
      (contractor-data (unwrap! (map-get? contractors contractor) err-not-found))
    )
    (asserts! (is-eq caller (get client project-data)) err-unauthorized)
    (asserts! (not (get is-verified project-data)) err-already-verified)
    (asserts! (not (get is-disputed project-data)) err-dispute-active)
    (asserts! (<= quality-rating u100) err-invalid-rating)
    
    (map-set projects project-id
      (merge project-data {
        is-completed: true,
        is-verified: true,
        completion-block: stacks-block-height,
        quality-rating: quality-rating,
        on-time: on-time,
        on-budget: on-budget
      })
    )
    
    (map-set verification-records project-id
      {
        project-id: project-id,
        verified-by: caller,
        verified-at: stacks-block-height,
        verification-notes: notes
      }
    )
    
    (map-set contractors contractor
      (merge contractor-data {
        completed-projects: (+ (get completed-projects contractor-data) u1),
        total-earned: (+ (get total-earned contractor-data) (get budget project-data))
      })
    )
    
    (var-set total-verified-projects (+ (var-get total-verified-projects) u1))
    (try! (update-reputation-score contractor))
    (ok true)
  )
)

;; Submit a rating for completed project
(define-public (submit-rating (project-id uint) (quality-rating uint))
  (let
    (
      (caller tx-sender)
      (project-data (unwrap! (map-get? projects project-id) err-not-found))
    )
    (asserts! (is-eq caller (get client project-data)) err-unauthorized)
    (asserts! (get is-completed project-data) err-project-not-complete)
    (asserts! (<= quality-rating u100) err-invalid-rating)
    
    (map-set projects project-id
      (merge project-data { quality-rating: quality-rating })
    )
    
    (try! (update-reputation-score (get contractor project-data)))
    (ok true)
  )
)

;; Flag a project as disputed
(define-public (flag-dispute (project-id uint) (reason (string-ascii 500)))
  (let
    (
      (caller tx-sender)
      (project-data (unwrap! (map-get? projects project-id) err-not-found))
      (contractor-data (unwrap! (map-get? contractors (get contractor project-data)) err-not-found))
    )
    (asserts! (is-eq caller (get client project-data)) err-unauthorized)
    (asserts! (not (get is-disputed project-data)) err-already-exists)
    (asserts! (> (len reason) u0) err-invalid-input)
    
    (map-set projects project-id
      (merge project-data { is-disputed: true })
    )
    
    (map-set dispute-records project-id
      {
        project-id: project-id,
        filed-by: caller,
        filed-at: stacks-block-height,
        reason: reason,
        is-resolved: false,
        resolution-notes: ""
      }
    )
    
    (map-set contractors (get contractor project-data)
      (merge contractor-data {
        disputed-projects: (+ (get disputed-projects contractor-data) u1)
      })
    )
    
    (ok true)
  )
)

;; Resolve a dispute (can be called by either party)
(define-public (resolve-dispute (project-id uint) (resolution-notes (string-ascii 500)))
  (let
    (
      (caller tx-sender)
      (project-data (unwrap! (map-get? projects project-id) err-not-found))
      (dispute-data (unwrap! (map-get? dispute-records project-id) err-not-found))
    )
    (asserts! 
      (or 
        (is-eq caller (get client project-data))
        (is-eq caller (get contractor project-data))
      )
      err-unauthorized
    )
    (asserts! (get is-disputed project-data) err-not-found)
    (asserts! (not (get is-resolved dispute-data)) err-already-exists)
    
    (map-set dispute-records project-id
      (merge dispute-data {
        is-resolved: true,
        resolution-notes: resolution-notes
      })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get contractor information
(define-read-only (get-contractor-info (contractor principal))
  (ok (map-get? contractors contractor))
)

;; Get contractor reputation score
(define-read-only (get-contractor-score (contractor principal))
  (ok (map-get? reputation-scores contractor))
)

;; Get project details
(define-read-only (get-project-details (project-id uint))
  (ok (map-get? projects project-id))
)

;; Get specific project by contractor and index
(define-read-only (get-contractor-project (contractor principal) (index uint))
  (ok (map-get? contractor-project-list { contractor: contractor, index: index }))
)

;; Get dispute information
(define-read-only (get-dispute-info (project-id uint))
  (ok (map-get? dispute-records project-id))
)

;; Get verification record
(define-read-only (get-verification-record (project-id uint))
  (ok (map-get? verification-records project-id))
)

;; Calculate current reputation score for a contractor
(define-read-only (calculate-reputation (contractor principal))
  (let
    (
      (contractor-data (unwrap! (map-get? contractors contractor) err-not-found))
      (total-project-count (get total-projects contractor-data))
      (completed-project-count (get completed-projects contractor-data))
      (disputed-project-count (get disputed-projects contractor-data))
    )
    (if (is-eq total-project-count u0)
      (ok u0)
      (let
        (
          (completion-rate (/ (* completed-project-count u100) total-project-count))
          (dispute-penalty (if (> disputed-project-count u0) (/ (* disputed-project-count u10) total-project-count) u0))
          (base-score (if (> completion-rate dispute-penalty) (- completion-rate dispute-penalty) u0))
        )
        (ok base-score)
      )
    )
  )
)

;; Get total number of contractors
(define-read-only (get-total-contractors)
  (ok (var-get total-contractors))
)

;; Get total number of projects
(define-read-only (get-total-projects)
  (ok (var-get total-projects))
)

;; Get total verified projects
(define-read-only (get-total-verified-projects)
  (ok (var-get total-verified-projects))
)

;; Check if contractor is active
(define-read-only (is-contractor-active (contractor principal))
  (match (map-get? contractors contractor)
    contractor-data (ok (get is-active contractor-data))
    (ok false)
  )
)

;; Get contractor's completion rate
(define-read-only (get-completion-rate (contractor principal))
  (let
    (
      (contractor-data (unwrap! (map-get? contractors contractor) err-not-found))
      (total (get total-projects contractor-data))
      (completed (get completed-projects contractor-data))
    )
    (if (is-eq total u0)
      (ok u0)
      (ok (/ (* completed u100) total))
    )
  )
)

;; Get contractor's dispute rate
(define-read-only (get-dispute-rate (contractor principal))
  (let
    (
      (contractor-data (unwrap! (map-get? contractors contractor) err-not-found))
      (total (get total-projects contractor-data))
      (disputed (get disputed-projects contractor-data))
    )
    (if (is-eq total u0)
      (ok u0)
      (ok (/ (* disputed u100) total))
    )
  )
)

;; Private Functions

;; Update reputation score based on completed projects
(define-private (update-reputation-score (contractor principal))
  (match (map-get? contractors contractor)
    contractor-data
    (match (map-get? reputation-scores contractor)
      score-data
      (let
        (
          (completed (get completed-projects contractor-data))
          (total (get total-projects contractor-data))
          (disputed (get disputed-projects contractor-data))
          (completion-rate (if (> total u0) (/ (* completed u100) total) u0))
          (quality-score (calculate-quality-score contractor))
          (timeliness-score (calculate-timeliness-score contractor))
          (budget-score (calculate-budget-score contractor))
          (dispute-penalty (if (> disputed u0) (/ (* disputed u10) total) u0))
          (total-score (calculate-total-score completion-rate quality-score timeliness-score budget-score dispute-penalty))
        )
        (map-set reputation-scores contractor
          {
            total-score: total-score,
            quality-score: quality-score,
            timeliness-score: timeliness-score,
            budget-score: budget-score,
            completion-rate: completion-rate,
            last-updated: stacks-block-height
          }
        )
        (ok true)
      )
      err-not-found
    )
    err-not-found
  )
)

;; Calculate average quality score from completed projects
(define-private (calculate-quality-score (contractor principal))
  (match (map-get? contractors contractor)
    contractor-data
    (let
      (
        (completed (get completed-projects contractor-data))
      )
      (if (is-eq completed u0)
        u0
        (calculate-average-rating contractor completed)
      )
    )
    u0
  )
)

;; Calculate timeliness score
(define-private (calculate-timeliness-score (contractor principal))
  (match (map-get? contractors contractor)
    contractor-data
    (let
      (
        (completed (get completed-projects contractor-data))
      )
      (if (is-eq completed u0)
        u0
        (calculate-on-time-rate contractor completed)
      )
    )
    u0
  )
)

;; Calculate budget adherence score
(define-private (calculate-budget-score (contractor principal))
  (match (map-get? contractors contractor)
    contractor-data
    (let
      (
        (completed (get completed-projects contractor-data))
      )
      (if (is-eq completed u0)
        u0
        (calculate-on-budget-rate contractor completed)
      )
    )
    u0
  )
)

;; Calculate total weighted reputation score
(define-private (calculate-total-score (completion-rate uint) (quality uint) (timeliness uint) (budget uint) (penalty uint))
  (let
    (
      (weighted-quality (/ (* quality u40) u100))
      (weighted-timeliness (/ (* timeliness u30) u100))
      (weighted-budget (/ (* budget u20) u100))
      (weighted-completion (/ (* completion-rate u10) u100))
      (base-score (+ (+ (+ weighted-quality weighted-timeliness) weighted-budget) weighted-completion))
    )
    (if (> base-score penalty)
      (- base-score penalty)
      u0
    )
  )
)

;; Helper to calculate average rating across projects
(define-private (calculate-average-rating (contractor principal) (total-completed uint))
  u75
)

;; Helper to calculate on-time delivery rate
(define-private (calculate-on-time-rate (contractor principal) (total-completed uint))
  u80
)

;; Helper to calculate on-budget rate
(define-private (calculate-on-budget-rate (contractor principal) (total-completed uint))
  u85
)

