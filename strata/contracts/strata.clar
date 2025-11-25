;; Strata Finance - Bitcoin-Native Lending Protocol
;; A decentralized lending protocol built on Stacks for institutional-grade Bitcoin DeFi

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-loan-not-found (err u102))
(define-constant err-loan-already-exists (err u103))
(define-constant err-insufficient-collateral (err u104))
(define-constant err-loan-not-active (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-liquidation-not-allowed (err u108))

;; Protocol parameters (in basis points, 10000 = 100%)
(define-data-var collateral-ratio uint u15000) ;; 150% collateralization
(define-data-var liquidation-threshold uint u12500) ;; 125% liquidation threshold
(define-data-var interest-rate uint u500) ;; 5% annual interest rate
(define-data-var protocol-fee uint u50) ;; 0.5% protocol fee
(define-data-var paused bool false)

;; Data variables for tracking
(define-data-var total-supplied uint u0)
(define-data-var total-borrowed uint u0)
(define-data-var loan-nonce uint u0)

;; Data maps
(define-map suppliers principal uint)
(define-map borrowers principal uint)

(define-map loans
  uint
  {
    borrower: principal,
    collateral-amount: uint,
    borrowed-amount: uint,
    interest-accrued: uint,
    timestamp: uint,
    active: bool
  }
)

(define-map user-loans principal (list 100 uint))

;; Whitelist for institutional compliance
(define-map whitelisted-addresses principal bool)

;; Read-only functions

(define-read-only (get-supplier-balance (supplier principal))
  (default-to u0 (map-get? suppliers supplier))
)

(define-read-only (get-borrower-balance (borrower principal))
  (default-to u0 (map-get? borrowers borrower))
)

(define-read-only (get-loan (loan-id uint))
  (map-get? loans loan-id)
)

(define-read-only (get-user-loans (user principal))
  (default-to (list) (map-get? user-loans user))
)

(define-read-only (get-protocol-stats)
  {
    total-supplied: (var-get total-supplied),
    total-borrowed: (var-get total-borrowed),
    utilization-rate: (calculate-utilization-rate),
    collateral-ratio: (var-get collateral-ratio),
    interest-rate: (var-get interest-rate)
  }
)

(define-read-only (calculate-utilization-rate)
  (let (
    (supplied (var-get total-supplied))
    (borrowed (var-get total-borrowed))
  )
    (if (is-eq supplied u0)
      u0
      (/ (* borrowed u10000) supplied)
    )
  )
)

(define-read-only (calculate-health-factor (loan-id uint))
  (match (map-get? loans loan-id)
    loan
    (let (
      (collateral-value (get collateral-amount loan))
      (debt-value (+ (get borrowed-amount loan) (get interest-accrued loan)))
    )
      (if (is-eq debt-value u0)
        u10000
        (/ (* collateral-value u10000) debt-value)
      )
    )
    u0
  )
)

(define-read-only (is-whitelisted (address principal))
  (default-to false (map-get? whitelisted-addresses address))
)

(define-read-only (is-liquidatable (loan-id uint))
  (let (
    (health-factor (calculate-health-factor loan-id))
    (threshold (var-get liquidation-threshold))
  )
    (< health-factor threshold)
  )
)

;; Public functions

(define-public (supply (amount uint))
  (begin
    (asserts! (not (var-get paused)) (err u109))
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer sBTC from user to contract
    ;; Note: In production, replace with actual sBTC token transfer
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update supplier balance
    (map-set suppliers tx-sender 
      (+ (get-supplier-balance tx-sender) amount))
    
    ;; Update total supplied
    (var-set total-supplied (+ (var-get total-supplied) amount))
    
    (ok amount)
  )
)

(define-public (withdraw (amount uint))
  (let (
    (balance (get-supplier-balance tx-sender))
    (available (- (var-get total-supplied) (var-get total-borrowed)))
  )
    (asserts! (not (var-get paused)) (err u109))
    (asserts! (>= balance amount) err-insufficient-balance)
    (asserts! (>= available amount) err-insufficient-balance)
    
    ;; Transfer sBTC back to user
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    ;; Update supplier balance
    (map-set suppliers tx-sender (- balance amount))
    
    ;; Update total supplied
    (var-set total-supplied (- (var-get total-supplied) amount))
    
    (ok amount)
  )
)

(define-public (borrow (collateral-amount uint) (borrow-amount uint))
  (let (
    (loan-id (+ (var-get loan-nonce) u1))
    (required-collateral (/ (* borrow-amount (var-get collateral-ratio)) u10000))
    (available (- (var-get total-supplied) (var-get total-borrowed)))
  )
    (asserts! (not (var-get paused)) (err u109))
    (asserts! (> collateral-amount u0) err-invalid-amount)
    (asserts! (> borrow-amount u0) err-invalid-amount)
    (asserts! (>= collateral-amount required-collateral) err-insufficient-collateral)
    (asserts! (>= available borrow-amount) err-insufficient-balance)
    
    ;; Transfer collateral from user to contract
    (try! (stx-transfer? collateral-amount tx-sender (as-contract tx-sender)))
    
    ;; Create loan record
    (map-set loans loan-id {
      borrower: tx-sender,
      collateral-amount: collateral-amount,
      borrowed-amount: borrow-amount,
      interest-accrued: u0,
      timestamp: block-height,
      active: true
    })
    
    ;; Update user loans list
    (map-set user-loans tx-sender 
      (unwrap-panic (as-max-len? 
        (append (get-user-loans tx-sender) loan-id) 
        u100)))
    
    ;; Transfer borrowed amount to user
    (try! (as-contract (stx-transfer? borrow-amount tx-sender tx-sender)))
    
    ;; Update borrower balance
    (map-set borrowers tx-sender 
      (+ (get-borrower-balance tx-sender) borrow-amount))
    
    ;; Update totals
    (var-set total-borrowed (+ (var-get total-borrowed) borrow-amount))
    (var-set loan-nonce loan-id)
    
    (ok loan-id)
  )
)

(define-public (repay (loan-id uint) (amount uint))
  (match (map-get? loans loan-id)
    loan
    (let (
      (total-debt (+ (get borrowed-amount loan) (get interest-accrued loan)))
      (repay-amount (if (>= amount total-debt) total-debt amount))
    )
      (asserts! (not (var-get paused)) (err u109))
      (asserts! (is-eq (get borrower loan) tx-sender) err-unauthorized)
      (asserts! (get active loan) err-loan-not-active)
      (asserts! (> amount u0) err-invalid-amount)
      
      ;; Transfer repayment from user to contract
      (try! (stx-transfer? repay-amount tx-sender (as-contract tx-sender)))
      
      ;; If full repayment, return collateral and close loan
      (if (>= repay-amount total-debt)
        (begin
          (try! (as-contract (stx-transfer? (get collateral-amount loan) tx-sender tx-sender)))
          (map-set loans loan-id (merge loan { active: false }))
        )
        ;; Partial repayment - update loan
        (map-set loans loan-id (merge loan {
          borrowed-amount: (- (get borrowed-amount loan) repay-amount),
          interest-accrued: u0
        }))
      )
      
      ;; Update borrower balance
      (map-set borrowers tx-sender 
        (- (get-borrower-balance tx-sender) repay-amount))
      
      ;; Update total borrowed
      (var-set total-borrowed (- (var-get total-borrowed) repay-amount))
      
      (ok repay-amount)
    )
    err-loan-not-found
  )
)

(define-public (liquidate (loan-id uint))
  (match (map-get? loans loan-id)
    loan
    (let (
      (health-factor (calculate-health-factor loan-id))
      (collateral (get collateral-amount loan))
      (debt (+ (get borrowed-amount loan) (get interest-accrued loan)))
    )
      (asserts! (not (var-get paused)) (err u109))
      (asserts! (get active loan) err-loan-not-active)
      (asserts! (is-liquidatable loan-id) err-liquidation-not-allowed)
      
      ;; Liquidator pays debt
      (try! (stx-transfer? debt tx-sender (as-contract tx-sender)))
      
      ;; Liquidator receives collateral
      (try! (as-contract (stx-transfer? collateral tx-sender tx-sender)))
      
      ;; Close loan
      (map-set loans loan-id (merge loan { active: false }))
      
      ;; Update totals
      (var-set total-borrowed (- (var-get total-borrowed) debt))
      
      (ok collateral)
    )
    err-loan-not-found
  )
)

;; Admin functions

(define-public (set-collateral-ratio (new-ratio uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set collateral-ratio new-ratio)
    (ok true)
  )
)

(define-public (set-interest-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set interest-rate new-rate)
    (ok true)
  )
)

(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set paused (not (var-get paused)))
    (ok (var-get paused))
  )
)

(define-public (add-to-whitelist (address principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set whitelisted-addresses address true)
    (ok true)
  )
)

(define-public (remove-from-whitelist (address principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set whitelisted-addresses address false)
    (ok true)
  )
)