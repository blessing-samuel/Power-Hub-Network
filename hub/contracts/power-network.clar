;; Power Hub Network Smart Contract
;; Manages power hubs, energy transactions, payments, and loyalty points

;; Constants
(define-constant admin-address tx-sender)
(define-constant err-admin-required (err u100))
(define-constant err-record-missing (err u101))
(define-constant err-access-denied (err u102))
(define-constant err-balance-too-low (err u103))
(define-constant err-hub-in-use (err u104))
(define-constant err-invalid-params (err u105))
(define-constant err-transaction-ongoing (err u106))
(define-constant err-hub-disabled (err u107))

;; Data Variables
(define-data-var hub-counter uint u0)
(define-data-var transaction-counter uint u0)
(define-data-var loyalty-rate uint u10)
(define-data-var service-fee uint u5)

;; Data Maps
(define-map power-hubs
  uint
  {
    operator: principal,
    address: (string-ascii 100),
    rate-per-unit: uint,
    output-capacity: uint,
    is-operational: bool,
    accumulated-earnings: uint
  }
)

(define-map energy-transactions
  uint
  {
    hub-id: uint,
    customer: principal,
    initiated-at: uint,
    completed-at: (optional uint),
    units-delivered: uint,
    final-charge: uint,
    is-ongoing: bool
  }
)

(define-map customer-deposits principal uint)
(define-map customer-loyalty-points principal uint)
(define-map hub-reviews uint { cumulative-stars: uint, review-count: uint })

;; Private Functions
(define-private (compute-charge (units uint) (rate-per-unit uint))
  (* units rate-per-unit)
)

(define-private (compute-loyalty (amount uint))
  (/ (* amount (var-get loyalty-rate)) u100)
)

(define-private (compute-service-fee (amount uint))
  (/ (* amount (var-get service-fee)) u100)
)

;; Read-Only Functions
(define-read-only (get-hub (hub-id uint))
  (map-get? power-hubs hub-id)
)

(define-read-only (get-transaction (transaction-id uint))
  (map-get? energy-transactions transaction-id)
)

(define-read-only (get-customer-deposit (customer principal))
  (default-to u0 (map-get? customer-deposits customer))
)

(define-read-only (get-loyalty-points (customer principal))
  (default-to u0 (map-get? customer-loyalty-points customer))
)

(define-read-only (get-hub-review (hub-id uint))
  (match (map-get? hub-reviews hub-id)
    review (ok { 
      average: (if (> (get review-count review) u0)
                  (/ (get cumulative-stars review) (get review-count review))
                  u0),
      count: (get review-count review)
    })
    (ok { average: u0, count: u0 })
  )
)

(define-read-only (get-hub-count)
  (var-get hub-counter)
)

(define-read-only (get-transaction-count)
  (var-get transaction-counter)
)

;; Public Functions

(define-public (register-hub (address (string-ascii 100)) (rate-per-unit uint) (output-capacity uint))
  (let
    (
      (hub-id (+ (var-get hub-counter) u1))
    )
    (asserts! (> rate-per-unit u0) err-invalid-params)
    (asserts! (> output-capacity u0) err-invalid-params)
    (map-set power-hubs hub-id {
      operator: tx-sender,
      address: address,
      rate-per-unit: rate-per-unit,
      output-capacity: output-capacity,
      is-operational: true,
      accumulated-earnings: u0
    })
    (var-set hub-counter hub-id)
    (ok hub-id)
  )
)

(define-public (update-hub-rate (hub-id uint) (new-rate uint))
  (let
    (
      (hub (unwrap! (map-get? power-hubs hub-id) err-record-missing))
    )
    (asserts! (is-eq tx-sender (get operator hub)) err-access-denied)
    (asserts! (> new-rate u0) err-invalid-params)
    (map-set power-hubs hub-id (merge hub { rate-per-unit: new-rate }))
    (ok true)
  )
)

(define-public (toggle-hub-status (hub-id uint))
  (let
    (
      (hub (unwrap! (map-get? power-hubs hub-id) err-record-missing))
    )
    (asserts! (is-eq tx-sender (get operator hub)) err-access-denied)
    (map-set power-hubs hub-id 
      (merge hub { is-operational: (not (get is-operational hub)) }))
    (ok true)
  )
)

(define-public (deposit-funds (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-params)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set customer-deposits tx-sender 
      (+ (get-customer-deposit tx-sender) amount))
    (ok true)
  )
)

(define-public (start-transaction (hub-id uint))
  (let
    (
      (hub (unwrap! (map-get? power-hubs hub-id) err-record-missing))
      (transaction-id (+ (var-get transaction-counter) u1))
    )
    (asserts! (get is-operational hub) err-hub-disabled)
    (map-set energy-transactions transaction-id {
      hub-id: hub-id,
      customer: tx-sender,
      initiated-at: block-height,
      completed-at: none,
      units-delivered: u0,
      final-charge: u0,
      is-ongoing: true
    })
    (var-set transaction-counter transaction-id)
    (ok transaction-id)
  )
)

(define-public (end-transaction (transaction-id uint) (units-delivered uint))
  (let
    (
      (transaction (unwrap! (map-get? energy-transactions transaction-id) err-record-missing))
      (hub (unwrap! (map-get? power-hubs (get hub-id transaction)) err-record-missing))
      (final-charge (compute-charge units-delivered (get rate-per-unit hub)))
      (customer-balance (get-customer-deposit (get customer transaction)))
      (service-fee-amount (compute-service-fee final-charge))
      (hub-earnings (- final-charge service-fee-amount))
      (loyalty (compute-loyalty final-charge))
    )
    (asserts! (is-eq tx-sender (get customer transaction)) err-access-denied)
    (asserts! (get is-ongoing transaction) err-record-missing)
    (asserts! (>= customer-balance final-charge) err-balance-too-low)
    (asserts! (> units-delivered u0) err-invalid-params)
    (map-set customer-deposits (get customer transaction) (- customer-balance final-charge))
    (try! (as-contract (stx-transfer? hub-earnings tx-sender (get operator hub))))
    (map-set power-hubs (get hub-id transaction)
      (merge hub { accumulated-earnings: (+ (get accumulated-earnings hub) hub-earnings) }))
    (map-set customer-loyalty-points (get customer transaction)
      (+ (get-loyalty-points (get customer transaction)) loyalty))
    (map-set energy-transactions transaction-id
      (merge transaction {
        completed-at: (some block-height),
        units-delivered: units-delivered,
        final-charge: final-charge,
        is-ongoing: false
      }))
    (ok final-charge)
  )
)

(define-public (rate-hub (hub-id uint) (stars uint))
  (let
    (
      (hub (unwrap! (map-get? power-hubs hub-id) err-record-missing))
      (current-review (default-to { cumulative-stars: u0, review-count: u0 } 
        (map-get? hub-reviews hub-id)))
    )
    (asserts! (and (>= stars u1) (<= stars u5)) err-invalid-params)
    (map-set hub-reviews hub-id {
      cumulative-stars: (+ (get cumulative-stars current-review) stars),
      review-count: (+ (get review-count current-review) u1)
    })
    (ok true)
  )
)

(define-public (redeem-loyalty (points uint))
  (let
    (
      (customer-points (get-loyalty-points tx-sender))
    )
    (asserts! (>= customer-points points) err-balance-too-low)
    (asserts! (> points u0) err-invalid-params)
    (map-set customer-loyalty-points tx-sender (- customer-points points))
    (map-set customer-deposits tx-sender (+ (get-customer-deposit tx-sender) points))
    (ok true)
  )
)

(define-public (withdraw-earnings (hub-id uint) (amount uint))
  (let
    (
      (hub (unwrap! (map-get? power-hubs hub-id) err-record-missing))
    )
    (asserts! (is-eq tx-sender (get operator hub)) err-access-denied)
    (asserts! (>= (get accumulated-earnings hub) amount) err-balance-too-low)
    (asserts! (> amount u0) err-invalid-params)
    (map-set power-hubs hub-id
      (merge hub { accumulated-earnings: (- (get accumulated-earnings hub) amount) }))
    (ok true)
  )
)

(define-public (set-loyalty-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender admin-address) err-admin-required)
    (asserts! (<= new-rate u100) err-invalid-params)
    (var-set loyalty-rate new-rate)
    (ok true)
  )
)

(define-public (set-service-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender admin-address) err-admin-required)
    (asserts! (<= new-fee u100) err-invalid-params)
    (var-set service-fee new-fee)
    (ok true)
  )
)