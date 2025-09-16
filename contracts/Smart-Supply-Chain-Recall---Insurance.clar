(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-invalid-batch (err u104))
(define-constant err-claim-already-processed (err u105))
(define-constant err-no-insurance (err u106))

(define-data-var oracle-address principal contract-owner)
(define-data-var insurance-pool uint u0)
(define-data-var next-batch-id uint u1)
(define-data-var next-policy-id uint u1)

(define-map product-batches
  { batch-id: uint }
  {
    manufacturer: principal,
    product-name: (string-ascii 50),
    quantity: uint,
    production-date: uint,
    is-recalled: bool,
    recall-date: (optional uint)
  }
)

(define-map insurance-policies
  { policy-id: uint }
  {
    batch-id: uint,
    policyholder: principal,
    premium: uint,
    coverage-amount: uint,
    active: bool,
    expiry-block: uint
  }
)

(define-map policyholder-to-batch
  { batch-id: uint, policyholder: principal }
  { policy-id: uint, active: bool }
)

(define-map processed-claims
  { batch-id: uint, policyholder: principal }
  { claimed: bool, amount: uint, claim-block: uint }
)

(define-public (set-oracle (new-oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set oracle-address new-oracle))
  )
)

(define-public (add-funds-to-pool (amount uint))
  (begin
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set insurance-pool (+ (var-get insurance-pool) amount))
    (ok amount)
  )
)

(define-public (register-batch (product-name (string-ascii 50)) (quantity uint))
  (let 
    (
      (batch-id (var-get next-batch-id))
      (current-block burn-block-height)
    )
    (asserts! (> quantity u0) err-invalid-batch)
    (map-set product-batches
      { batch-id: batch-id }
      {
        manufacturer: tx-sender,
        product-name: product-name,
        quantity: quantity,
        production-date: current-block,
        is-recalled: false,
        recall-date: none
      }
    )
    (var-set next-batch-id (+ batch-id u1))
    (ok batch-id)
  )
)

(define-public (purchase-insurance (batch-id uint) (premium uint) (coverage-amount uint) (duration uint))
  (let
    (
      (policy-id (var-get next-policy-id))
      (current-block burn-block-height)
      (expiry-block (+ current-block duration))
      (batch (unwrap! (map-get? product-batches { batch-id: batch-id }) err-not-found))
    )
    (asserts! (not (get is-recalled batch)) err-invalid-batch)
    (asserts! (> coverage-amount u0) err-insufficient-funds)
    (try! (stx-transfer? premium tx-sender (as-contract tx-sender)))
    (var-set insurance-pool (+ (var-get insurance-pool) premium))
    (map-set insurance-policies
      { policy-id: policy-id }
      {
        batch-id: batch-id,
        policyholder: tx-sender,
        premium: premium,
        coverage-amount: coverage-amount,
        active: true,
        expiry-block: expiry-block
      }
    )
    (map-set policyholder-to-batch
      { batch-id: batch-id, policyholder: tx-sender }
      { policy-id: policy-id, active: true }
    )
    (var-set next-policy-id (+ policy-id u1))
    (ok policy-id)
  )
)

(define-public (trigger-recall (batch-id uint))
  (let
    (
      (batch (unwrap! (map-get? product-batches { batch-id: batch-id }) err-not-found))
      (current-block burn-block-height)
    )
    (asserts! (is-eq tx-sender (var-get oracle-address)) err-owner-only)
    (asserts! (not (get is-recalled batch)) err-already-exists)
    (map-set product-batches
      { batch-id: batch-id }
      (merge batch { is-recalled: true, recall-date: (some current-block) })
    )
    (ok true)
  )
)

(define-public (process-claim (batch-id uint))
  (let
    (
      (batch (unwrap! (map-get? product-batches { batch-id: batch-id }) err-not-found))
      (current-block burn-block-height)
      (existing-claim (map-get? processed-claims { batch-id: batch-id, policyholder: tx-sender }))
      (policy-link (unwrap! (map-get? policyholder-to-batch { batch-id: batch-id, policyholder: tx-sender }) err-no-insurance))
    )
    (asserts! (get is-recalled batch) err-invalid-batch)
    (asserts! (is-none existing-claim) err-claim-already-processed)
    (asserts! (get active policy-link) err-no-insurance)
    
    (let 
      (
        (policy-id (get policy-id policy-link))
        (policy (unwrap! (map-get? insurance-policies { policy-id: policy-id }) err-no-insurance))
      )
      (asserts! (get active policy) err-no-insurance)
      (asserts! (> (get expiry-block policy) current-block) err-no-insurance)
      
      (let
        (
          (coverage (get coverage-amount policy))
          (pool-balance (var-get insurance-pool))
        )
        (asserts! (>= pool-balance coverage) err-insufficient-funds)
        (try! (as-contract (stx-transfer? coverage tx-sender tx-sender)))
        (var-set insurance-pool (- pool-balance coverage))
        (map-set processed-claims
          { batch-id: batch-id, policyholder: tx-sender }
          { claimed: true, amount: coverage, claim-block: current-block }
        )
        (map-set policyholder-to-batch
          { batch-id: batch-id, policyholder: tx-sender }
          (merge policy-link { active: false })
        )
        (ok coverage)
      )
    )
  )
)

(define-read-only (get-batch-info (batch-id uint))
  (map-get? product-batches { batch-id: batch-id })
)

(define-read-only (get-policy-info (policy-id uint))
  (map-get? insurance-policies { policy-id: policy-id })
)

(define-read-only (get-claim-status (batch-id uint) (policyholder principal))
  (map-get? processed-claims { batch-id: batch-id, policyholder: policyholder })
)

(define-read-only (get-pool-balance)
  (var-get insurance-pool)
)

(define-read-only (get-oracle-address)
  (var-get oracle-address)
)

(define-read-only (has-active-policy (batch-id uint) (policyholder principal))
  (match (map-get? policyholder-to-batch { batch-id: batch-id, policyholder: policyholder })
    policy-link (get active policy-link)
    false
  )
)
