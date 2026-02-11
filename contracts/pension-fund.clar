;; Pension Fraud Prevention System
;; A blockchain-based pension distribution contract with biometric verification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-biometric-mismatch (err u106))
(define-constant err-account-suspended (err u107))
(define-constant err-cooldown-active (err u108))
(define-constant err-max-attempts-reached (err u109))
(define-constant err-system-paused (err u110))
(define-constant err-invalid-parameters (err u111))
(define-constant err-withdrawal-limit-exceeded (err u112))

;; Data Variables
(define-data-var total-pool-balance uint u0)
(define-data-var total-beneficiaries uint u0)
(define-data-var total-withdrawals uint u0)
(define-data-var system-paused bool false)
(define-data-var min-withdrawal-amount uint u100000000) ;; 100 STX in microSTX
(define-data-var max-withdrawal-amount uint u10000000000) ;; 10,000 STX in microSTX
(define-data-var cooldown-period uint u144) ;; blocks (~24 hours)
(define-data-var max-failed-attempts uint u3)
(define-data-var withdrawal-counter uint u0)

;; Data Maps
(define-map beneficiaries
  principal
  {
    name: (string-ascii 100),
    age: uint,
    retirement-date: uint,
    biometric-hash: (buff 32),
    monthly-allocation: uint,
    total-allocated: uint,
    total-withdrawn: uint,
    last-withdrawal-block: uint,
    failed-attempts: uint,
    is-active: bool,
    is-suspended: bool,
    registration-block: uint
  }
)

(define-map withdrawal-history
  uint
  {
    beneficiary: principal,
    amount: uint,
    height: uint,
    timestamp: uint,
    verification-hash: (buff 32)
  }
)

(define-map verification-logs
  { beneficiary: principal, attempt-id: uint }
  {
    height: uint,
    success: bool,
    biometric-hash: (buff 32)
  }
)

(define-map beneficiary-withdrawal-count
  principal
  uint
)

(define-map monthly-withdrawal-total
  { beneficiary: principal, month: uint }
  uint
)

;; Private Functions
(define-private (calculate-month (height uint))
  (/ height u4320) ;; Approximate blocks per month (144 blocks/day * 30 days)
)

(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (verify-biometric-internal (stored-hash (buff 32)) (provided-hash (buff 32)))
  (is-eq stored-hash provided-hash)
)

(define-private (increment-withdrawal-counter)
  (let
    (
      (current (var-get withdrawal-counter))
    )
    (var-set withdrawal-counter (+ current u1))
    current
  )
)

(define-private (log-verification-attempt (beneficiary principal) (biometric-hash (buff 32)) (success bool) (height uint))
  (let
    (
      (attempt-count (default-to u0 (map-get? beneficiary-withdrawal-count beneficiary)))
    )
    (map-set verification-logs
      { beneficiary: beneficiary, attempt-id: attempt-count }
      {
        height: height,
        success: success,
        biometric-hash: biometric-hash
      }
    )
    (ok true)
  )
)

(define-private (record-withdrawal (beneficiary principal) (amount uint) (verification-hash (buff 32)) (height uint))
  (let
    (
      (withdrawal-id (increment-withdrawal-counter))
    )
    (map-set withdrawal-history
      withdrawal-id
      {
        beneficiary: beneficiary,
        amount: amount,
        height: height,
        timestamp: height,
        verification-hash: verification-hash
      }
    )
    (var-set total-withdrawals (+ (var-get total-withdrawals) amount))
    (ok withdrawal-id)
  )
)

(define-private (update-beneficiary-after-withdrawal (beneficiary principal) (amount uint) (height uint))
  (let
    (
      (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary) err-not-found))
    )
    (map-set beneficiaries
      beneficiary
      (merge beneficiary-data {
        total-withdrawn: (+ (get total-withdrawn beneficiary-data) amount),
        last-withdrawal-block: height,
        failed-attempts: u0
      })
    )
    (ok true)
  )
)

(define-private (check-cooldown (last-block uint) (height uint))
  (>= (- height last-block) (var-get cooldown-period))
)

(define-private (check-monthly-limit (beneficiary principal) (amount uint) (height uint))
  (match (map-get? beneficiaries beneficiary)
    beneficiary-data
      (let
        (
          (current-month (calculate-month height))
          (current-total (default-to u0 (map-get? monthly-withdrawal-total { beneficiary: beneficiary, month: current-month })))
          (monthly-limit (get monthly-allocation beneficiary-data))
        )
        (<= (+ current-total amount) monthly-limit)
      )
    false
  )
)

(define-private (update-monthly-withdrawal (beneficiary principal) (amount uint) (height uint))
  (let
    (
      (current-month (calculate-month height))
      (current-total (default-to u0 (map-get? monthly-withdrawal-total { beneficiary: beneficiary, month: current-month })))
    )
    (map-set monthly-withdrawal-total
      { beneficiary: beneficiary, month: current-month }
      (+ current-total amount)
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-beneficiary-info (beneficiary principal))
  (map-get? beneficiaries beneficiary)
)

(define-read-only (get-withdrawal-record (withdrawal-id uint))
  (map-get? withdrawal-history withdrawal-id)
)

(define-read-only (get-verification-log (beneficiary principal) (attempt-id uint))
  (map-get? verification-logs { beneficiary: beneficiary, attempt-id: attempt-id })
)

(define-read-only (get-total-pool-balance)
  (var-get total-pool-balance)
)

(define-read-only (get-total-beneficiaries)
  (var-get total-beneficiaries)
)

(define-read-only (get-total-withdrawals)
  (var-get total-withdrawals)
)

(define-read-only (is-system-paused)
  (var-get system-paused)
)

(define-read-only (get-min-withdrawal)
  (var-get min-withdrawal-amount)
)

(define-read-only (get-max-withdrawal)
  (var-get max-withdrawal-amount)
)

(define-read-only (get-cooldown-period)
  (var-get cooldown-period)
)

(define-read-only (get-max-failed-attempts)
  (var-get max-failed-attempts)
)

(define-read-only (get-beneficiary-balance (beneficiary principal))
  (match (map-get? beneficiaries beneficiary)
    beneficiary-data (ok (- (get total-allocated beneficiary-data) (get total-withdrawn beneficiary-data)))
    err-not-found
  )
)

(define-read-only (get-monthly-withdrawn (beneficiary principal) (month uint))
  (ok (default-to u0 (map-get? monthly-withdrawal-total { beneficiary: beneficiary, month: month })))
)

(define-read-only (verify-eligibility (beneficiary principal))
  (let
    (
      (current-height stacks-block-height)
    )
    (match (map-get? beneficiaries beneficiary)
      beneficiary-data
        (ok {
          is-active: (get is-active beneficiary-data),
          is-suspended: (get is-suspended beneficiary-data),
          cooldown-passed: (check-cooldown (get last-withdrawal-block beneficiary-data) current-height),
          failed-attempts: (get failed-attempts beneficiary-data),
          has-balance: (> (- (get total-allocated beneficiary-data) (get total-withdrawn beneficiary-data)) u0)
        })
      err-not-found
    )
  )
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Public Functions
(define-public (register-beneficiary 
    (beneficiary principal)
    (name (string-ascii 100))
    (age uint)
    (retirement-date uint)
    (biometric-hash (buff 32))
    (monthly-allocation uint)
    (total-allocated uint)
  )
  (let
    (
      (current-height burn-block-height)
    )
    (asserts! (is-owner) err-owner-only)
    (asserts! (is-none (map-get? beneficiaries beneficiary)) err-already-exists)
    (asserts! (> monthly-allocation u0) err-invalid-amount)
    (asserts! (>= total-allocated monthly-allocation) err-invalid-parameters)
    (asserts! (>= age u18) err-invalid-parameters)
    
    (map-set beneficiaries
      beneficiary
      {
        name: name,
        age: age,
        retirement-date: retirement-date,
        biometric-hash: biometric-hash,
        monthly-allocation: monthly-allocation,
        total-allocated: total-allocated,
        total-withdrawn: u0,
        last-withdrawal-block: u0,
        failed-attempts: u0,
        is-active: true,
        is-suspended: false,
        registration-block: current-height
      }
    )
    
    (var-set total-beneficiaries (+ (var-get total-beneficiaries) u1))
    (ok true)
  )
)

(define-public (request-withdrawal (amount uint) (biometric-hash (buff 32)))
  (let
    (
      (beneficiary tx-sender)
      (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary) err-not-found))
      (available-balance (- (get total-allocated beneficiary-data) (get total-withdrawn beneficiary-data)))
      (current-height burn-block-height)
    )
    ;; System checks
    (asserts! (not (var-get system-paused)) err-system-paused)
    
    ;; Beneficiary status checks
    (asserts! (get is-active beneficiary-data) err-unauthorized)
    (asserts! (not (get is-suspended beneficiary-data)) err-account-suspended)
    
    ;; Attempt limit check
    (asserts! (< (get failed-attempts beneficiary-data) (var-get max-failed-attempts)) err-max-attempts-reached)
    
    ;; Cooldown check
    (asserts! (check-cooldown (get last-withdrawal-block beneficiary-data) current-height) err-cooldown-active)
    
    ;; Amount validation
    (asserts! (>= amount (var-get min-withdrawal-amount)) err-invalid-amount)
    (asserts! (<= amount (var-get max-withdrawal-amount)) err-withdrawal-limit-exceeded)
    (asserts! (<= amount available-balance) err-insufficient-funds)
    
    ;; Pool balance check
    (asserts! (<= amount (var-get total-pool-balance)) err-insufficient-funds)
    
    ;; Monthly limit check
    (asserts! (check-monthly-limit beneficiary amount current-height) err-withdrawal-limit-exceeded)
    
    ;; Biometric verification
    (asserts! (verify-biometric-internal (get biometric-hash beneficiary-data) biometric-hash) 
      (begin
        ;; Log failed attempt
        (unwrap-panic (log-verification-attempt beneficiary biometric-hash false current-height))
        ;; Increment failed attempts
        (map-set beneficiaries
          beneficiary
          (merge beneficiary-data {
            failed-attempts: (+ (get failed-attempts beneficiary-data) u1)
          })
        )
        err-biometric-mismatch
      )
    )
    
    ;; Log successful verification
    (unwrap! (log-verification-attempt beneficiary biometric-hash true current-height) err-unauthorized)
    
    ;; Process withdrawal
    (unwrap! (record-withdrawal beneficiary amount biometric-hash current-height) err-unauthorized)
    (unwrap! (update-beneficiary-after-withdrawal beneficiary amount current-height) err-unauthorized)
    (unwrap! (update-monthly-withdrawal beneficiary amount current-height) err-unauthorized)
    
    ;; Update pool balance
    (var-set total-pool-balance (- (var-get total-pool-balance) amount))
    
    ;; Transfer funds
    (try! (as-contract (stx-transfer? amount tx-sender beneficiary)))
    
    (ok amount)
  )
)

(define-public (update-biometric (new-biometric-hash (buff 32)) (current-biometric-hash (buff 32)))
  (let
    (
      (beneficiary tx-sender)
      (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary) err-not-found))
    )
    ;; Verify current biometric before allowing update
    (asserts! (verify-biometric-internal (get biometric-hash beneficiary-data) current-biometric-hash) err-biometric-mismatch)
    (asserts! (get is-active beneficiary-data) err-unauthorized)
    (asserts! (not (get is-suspended beneficiary-data)) err-account-suspended)
    
    (map-set beneficiaries
      beneficiary
      (merge beneficiary-data {
        biometric-hash: new-biometric-hash
      })
    )
    
    (ok true)
  )
)

(define-public (suspend-beneficiary (beneficiary principal))
  (let
    (
      (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary) err-not-found))
    )
    (asserts! (is-owner) err-owner-only)
    
    (map-set beneficiaries
      beneficiary
      (merge beneficiary-data {
        is-suspended: true
      })
    )
    
    (ok true)
  )
)

(define-public (reactivate-beneficiary (beneficiary principal))
  (let
    (
      (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary) err-not-found))
    )
    (asserts! (is-owner) err-owner-only)
    
    (map-set beneficiaries
      beneficiary
      (merge beneficiary-data {
        is-suspended: false,
        failed-attempts: u0
      })
    )
    
    (ok true)
  )
)

(define-public (add-funds-to-pool (amount uint))
  (begin
    (asserts! (is-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set total-pool-balance (+ (var-get total-pool-balance) amount))
    
    (ok true)
  )
)

(define-public (emergency-pause)
  (begin
    (asserts! (is-owner) err-owner-only)
    (var-set system-paused true)
    (ok true)
  )
)

(define-public (emergency-unpause)
  (begin
    (asserts! (is-owner) err-owner-only)
    (var-set system-paused false)
    (ok true)
  )
)

(define-public (update-min-withdrawal (new-amount uint))
  (begin
    (asserts! (is-owner) err-owner-only)
    (asserts! (> new-amount u0) err-invalid-amount)
    (asserts! (< new-amount (var-get max-withdrawal-amount)) err-invalid-parameters)
    
    (var-set min-withdrawal-amount new-amount)
    (ok true)
  )
)

(define-public (update-max-withdrawal (new-amount uint))
  (begin
    (asserts! (is-owner) err-owner-only)
    (asserts! (> new-amount (var-get min-withdrawal-amount)) err-invalid-parameters)
    
    (var-set max-withdrawal-amount new-amount)
    (ok true)
  )
)

(define-public (update-cooldown-period (new-period uint))
  (begin
    (asserts! (is-owner) err-owner-only)
    (asserts! (> new-period u0) err-invalid-parameters)
    
    (var-set cooldown-period new-period)
    (ok true)
  )
)

(define-public (update-max-failed-attempts (new-max uint))
  (begin
    (asserts! (is-owner) err-owner-only)
    (asserts! (> new-max u0) err-invalid-parameters)
    
    (var-set max-failed-attempts new-max)
    (ok true)
  )
)

(define-public (deactivate-beneficiary (beneficiary principal))
  (let
    (
      (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary) err-not-found))
    )
    (asserts! (is-owner) err-owner-only)
    
    (map-set beneficiaries
      beneficiary
      (merge beneficiary-data {
        is-active: false
      })
    )
    
    (ok true)
  )
)

(define-public (activate-beneficiary (beneficiary principal))
  (let
    (
      (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary) err-not-found))
    )
    (asserts! (is-owner) err-owner-only)
    
    (map-set beneficiaries
      beneficiary
      (merge beneficiary-data {
        is-active: true
      })
    )
    
    (ok true)
  )
)

(define-public (update-beneficiary-allocation (beneficiary principal) (new-monthly-allocation uint) (new-total-allocated uint))
  (let
    (
      (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary) err-not-found))
    )
    (asserts! (is-owner) err-owner-only)
    (asserts! (> new-monthly-allocation u0) err-invalid-amount)
    (asserts! (>= new-total-allocated new-monthly-allocation) err-invalid-parameters)
    
    (map-set beneficiaries
      beneficiary
      (merge beneficiary-data {
        monthly-allocation: new-monthly-allocation,
        total-allocated: new-total-allocated
      })
    )
    
    (ok true)
  )
)

(define-public (reset-failed-attempts (beneficiary principal))
  (let
    (
      (beneficiary-data (unwrap! (map-get? beneficiaries beneficiary) err-not-found))
    )
    (asserts! (is-owner) err-owner-only)
    
    (map-set beneficiaries
      beneficiary
      (merge beneficiary-data {
        failed-attempts: u0
      })
    )
    
    (ok true)
  )
)

;; title: pension-fund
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

