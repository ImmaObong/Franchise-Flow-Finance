;; franchise-royalty-automator.clar
;;
;; This contract automates the collection and distribution of franchise royalty fees.
;; Franchisees deposit revenue (in STX), and the contract automatically transfers
;; the royalty portion to the franchisor based on a predetermined royalty percentage.

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;;;;;;;;;;;;;; Constants ;;;;;;;;;;;;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_FRANCHISEE_NOT_REGISTERED (err u101))
(define-constant ERR_INVALID_ROYALTY_RATE (err u102))
(define-constant ERR_ZERO_DEPOSIT_AMOUNT (err u103))
(define-constant ERR_ALREADY_REGISTERED (err u104))
(define-constant ERR_PAYMENT_FAILED (err u105))

;; Basis points for royalty calculation (1% = 100)
(define-constant BASIS_POINTS u10000)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;;;;;;;;;;;; Data Storage ;;;;;;;;;;;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; The principal of the master franchisor
(define-data-var franchisor-principal principal CONTRACT_OWNER)

;; Map of registered franchisee principals to their royalty rate in basis points (e.g., 500 for 5%)
(define-map franchisee-royalty-rates principal uint)

;; Map to track total royalties paid by each franchisee
(define-map total-royalties-paid principal uint)

;; Map to track total revenue deposited by each franchisee
(define-map total-revenue-deposited principal uint)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;;;;;;; Administrative Functions ;;;;;;;;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; @desc Sets the principal for the master franchisor.
;; @param new-franchisor: The principal of the franchisor.
;; @returns (response bool)
(define-public (set-franchisor (new-franchisor principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set franchisor-principal new-franchisor)
    (ok true)
  )
)

;; @desc Registers a new franchisee with a specific royalty rate.
;; @param franchisee: The principal of the franchisee.
;; @param royalty-rate-basis-points: The royalty fee in basis points (e.g., 500 for 5%).
;; @returns (response bool)
(define-public (register-franchisee (franchisee principal) (royalty-rate-basis-points uint))
  (begin
    (asserts! (is-eq tx-sender (var-get franchisor-principal)) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? franchisee-royalty-rates franchisee)) ERR_ALREADY_REGISTERED)
    (asserts! (<= royalty-rate-basis-points BASIS_POINTS) ERR_INVALID_ROYALTY_RATE)
    (map-set franchisee-royalty-rates franchisee royalty-rate-basis-points)
    (map-set total-royalties-paid franchisee u0)
    (map-set total-revenue-deposited franchisee u0)
    (ok true)
  )
)

;; @desc Updates the royalty rate for an existing franchisee.
;; @param franchisee: The principal of the franchisee.
;; @param new-royalty-rate-basis-points: The new royalty rate.
;; @returns (response bool)
(define-public (update-franchisee-rate (franchisee principal) (new-royalty-rate-basis-points uint))
  (begin
    (asserts! (is-eq tx-sender (var-get franchisor-principal)) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? franchisee-royalty-rates franchisee)) ERR_FRANCHISEE_NOT_REGISTERED)
    (asserts! (<= new-royalty-rate-basis-points BASIS_POINTS) ERR_INVALID_ROYALTY_RATE)
    (map-set franchisee-royalty-rates franchisee new-royalty-rate-basis-points)
    (ok true)
  )
)


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;;;;;;;; Core Payment Logic ;;;;;;;;;;;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; @desc A franchisee deposits revenue. The contract automatically calculates and sends the royalty fee.
;; @param amount: The total revenue amount in microSTX being deposited.
;; @returns (response bool)
(define-public (deposit-revenue-and-pay-royalty (amount uint))
  (let
    (
      (franchisee tx-sender)
      (royalty-rate-option (map-get? franchisee-royalty-rates franchisee))
    )
    (asserts! (is-some royalty-rate-option) ERR_FRANCHISEE_NOT_REGISTERED)
    (asserts! (> amount u0) ERR_ZERO_DEPOSIT_AMOUNT)

    (let
      (
        (royalty-rate (unwrap-panic royalty-rate-option))
        (royalty-amount (/ (* amount royalty-rate) BASIS_POINTS))
        (franchisor (var-get franchisor-principal))
      )
      ;; Transfer royalty portion to franchisor
      (try! (stx-transfer? royalty-amount franchisee franchisor))

      ;; Update ledgers after successful transfer
      (try! (update-ledgers franchisee amount royalty-amount))

      ;; Print event log
      (print {
        action: "royalty-payment",
        franchisee: franchisee,
        total-deposited: amount,
        royalty-paid: royalty-amount,
        franchisee-kept: (- amount royalty-amount)
      })

      (ok true)
    )
  )
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;;;;;;;; Private Helper Functions ;;;;;;;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; @desc Private function to update the accounting ledgers after a successful payment.
;; @param franchisee: The principal of the franchisee.
;; @param deposited-amount: The total amount deposited.
;; @param royalty-amount: The royalty amount paid.
(define-private (update-ledgers (franchisee principal) (deposited-amount uint) (royalty-amount uint))
  (let
    (
      (current-total-revenue (default-to u0 (map-get? total-revenue-deposited franchisee)))
      (current-total-royalty (default-to u0 (map-get? total-royalties-paid franchisee)))
    )
    (map-set total-revenue-deposited franchisee (+ current-total-revenue deposited-amount))
    (map-set total-royalties-paid franchisee (+ current-total-royalty royalty-amount))
    (ok true)
  )
)


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;;;;;;;;;;;; Read-Only Functions ;;;;;;;;;;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; @desc Gets the royalty rate for a specific franchisee.
;; @param franchisee: The principal of the franchisee.
;; @returns (optional uint) The rate in basis points.
(define-read-only (get-franchisee-rate (franchisee principal))
  (map-get? franchisee-royalty-rates franchisee)
)

;; @desc Gets the total royalty amount paid by a franchisee.
;; @param franchisee: The principal of the franchisee.
;; @returns uint
(define-read-only (get-total-royalty-paid (franchisee principal))
  (default-to u0 (map-get? total-royalties-paid franchisee))
)

;; @desc Gets the total revenue deposited by a franchisee.
;; @param franchisee: The principal of the franchisee.
;; @returns uint
(define-read-only (get-total-revenue-deposited (franchisee principal))
  (default-to u0 (map-get? total-revenue-deposited franchisee))
)

;; @desc Gets the principal of the franchisor.
;; @returns principal
(define-read-only (get-franchisor)
  (var-get franchisor-principal)
)

;; @desc Calculates the expected royalty for a given amount and franchisee.
;; @param franchisee: The principal of the franchisee.
;; @param potential-amount: The amount to calculate the royalty for.
;; @returns (response uint) The calculated royalty amount.
(define-read-only (calculate-royalty-for-amount (franchisee principal) (potential-amount uint))
  (let ((royalty-rate-option (map-get? franchisee-royalty-rates franchisee)))
    (asserts! (is-some royalty-rate-option) ERR_FRANCHISEE_NOT_REGISTERED)
    (ok (/ (* potential-amount (unwrap-panic royalty-rate-option)) BASIS_POINTS))
  )
)