
;; title: RetireEarn
;; version: 1.0.0
;; summary: A DeFi lending protocol optimized for retirement savings with long-term strategies
;; description: RetireEarn allows users to deposit STX for retirement savings with enhanced rewards 
;;              for longer commitment periods. Users can lend to borrowers and earn interest based on 
;;              their lock-up duration.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-loan-active (err u104))
(define-constant err-loan-not-active (err u105))
(define-constant err-early-withdrawal (err u106))
(define-constant err-invalid-duration (err u107))
(define-constant err-loan-expired (err u108))

;; Minimum deposit amount (1 STX in microSTX)
(define-constant min-deposit u1000000)

;; Retirement plan durations in blocks (assuming ~10 minute blocks)
(define-constant short-term-blocks u52560)   ;; ~1 year
(define-constant medium-term-blocks u262800) ;; ~5 years  
(define-constant long-term-blocks u525600)   ;; ~10 years

;; Interest rates (basis points: 100 = 1%)
(define-constant base-interest-rate u500)      ;; 5% base rate
(define-constant short-term-bonus u200)       ;; +2% for 1 year lock
(define-constant medium-term-bonus u400)      ;; +4% for 5 year lock
(define-constant long-term-bonus u800)        ;; +8% for 10 year lock

;; data vars
(define-data-var total-deposits uint u0)
(define-data-var total-loans uint u0)
(define-data-var next-loan-id uint u1)
(define-data-var protocol-fee-rate uint u50) ;; 0.5% protocol fee

;; data maps
;; User retirement accounts
(define-map user-accounts
  { user: principal }
  {
    balance: uint,
    deposit-block: uint,
    lock-duration: uint,
    total-earned: uint,
    last-claim-block: uint
  }
)

;; Loan requests from borrowers
(define-map loans
  { loan-id: uint }
  {
    borrower: principal,
    amount: uint,
    interest-rate: uint,
    duration-blocks: uint,
    start-block: uint,
    is-active: bool,
    is-repaid: bool,
    collateral: uint
  }
)

;; Track lenders for each loan
(define-map loan-lenders
  { loan-id: uint, lender: principal }
  { amount-lent: uint, claimed: bool }
)

;; public functions

;; Deposit STX for retirement savings with specified lock duration
(define-public (deposit (amount uint) (lock-duration uint))
  (let (
    (sender tx-sender)
    (current-block block-height)
    (existing-account (map-get? user-accounts { user: sender }))
  )
    (asserts! (>= amount min-deposit) err-invalid-amount)
    (asserts! (or (is-eq lock-duration short-term-blocks)
                  (is-eq lock-duration medium-term-blocks)  
                  (is-eq lock-duration long-term-blocks)) err-invalid-duration)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount sender (as-contract tx-sender)))
    
    ;; Update or create user account
    (match existing-account
      account (map-set user-accounts
                { user: sender }
                {
                  balance: (+ (get balance account) amount),
                  deposit-block: current-block,
                  lock-duration: lock-duration,
                  total-earned: (get total-earned account),
                  last-claim-block: current-block
                })
      (map-set user-accounts
        { user: sender }
        {
          balance: amount,
          deposit-block: current-block,
          lock-duration: lock-duration,
          total-earned: u0,
          last-claim-block: current-block
        })
    )
    
    ;; Update total deposits
    (var-set total-deposits (+ (var-get total-deposits) amount))
    
    (ok amount)
  )
)

;; Create a loan request that retirement savers can fund
(define-public (request-loan (amount uint) (duration-blocks uint) (collateral uint))
  (let (
    (loan-id (var-get next-loan-id))
    (sender tx-sender)
  )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> duration-blocks u0) err-invalid-duration)
    (asserts! (>= collateral (/ (* amount u150) u100)) err-insufficient-balance) ;; 150% collateralization
    
    ;; Transfer collateral to contract
    (try! (stx-transfer? collateral sender (as-contract tx-sender)))
    
    ;; Create loan record
    (map-set loans
      { loan-id: loan-id }
      {
        borrower: sender,
        amount: amount,
        interest-rate: (calculate-loan-interest-rate duration-blocks),
        duration-blocks: duration-blocks,
        start-block: u0,
        is-active: false,
        is-repaid: false,
        collateral: collateral
      }
    )
    
    (var-set next-loan-id (+ loan-id u1))
    
    (ok loan-id)
  )
)

;; Fund a loan request (only retirement account holders can lend)
(define-public (fund-loan (loan-id uint) (amount uint))
  (let (
    (sender tx-sender)
    (loan (unwrap! (map-get? loans { loan-id: loan-id }) err-not-found))
    (user-account (unwrap! (map-get? user-accounts { user: sender }) err-not-found))
  )
    (asserts! (not (get is-active loan)) err-loan-active)
    (asserts! (<= amount (get balance user-account)) err-insufficient-balance)
    (asserts! (<= amount (get amount loan)) err-invalid-amount)
    
    ;; Update user's available balance
    (map-set user-accounts
      { user: sender }
      (merge user-account { balance: (- (get balance user-account) amount) })
    )
    
    ;; Record lender participation
    (map-set loan-lenders
      { loan-id: loan-id, lender: sender }
      { amount-lent: amount, claimed: false }
    )
    
    ;; If loan is fully funded, activate it
    (if (is-eq amount (get amount loan))
      (begin
        (map-set loans
          { loan-id: loan-id }
          (merge loan {
            is-active: true,
            start-block: block-height
          })
        )
        ;; Transfer loan amount to borrower
        (as-contract (stx-transfer? amount tx-sender (get borrower loan)))
      )
      (ok true)
    )
  )
)

;; Repay a loan with interest
(define-public (repay-loan (loan-id uint))
  (let (
    (sender tx-sender)
    (loan (unwrap! (map-get? loans { loan-id: loan-id }) err-not-found))
    (repayment-amount (calculate-repayment-amount loan-id))
  )
    (asserts! (is-eq sender (get borrower loan)) err-owner-only)
    (asserts! (get is-active loan) err-loan-not-active)
    (asserts! (not (get is-repaid loan)) err-loan-active)
    
    ;; Transfer repayment to contract
    (try! (stx-transfer? repayment-amount sender (as-contract tx-sender)))
    
    ;; Mark loan as repaid
    (map-set loans
      { loan-id: loan-id }
      (merge loan { is-repaid: true, is-active: false })
    )
    
    ;; Return collateral to borrower
    (try! (as-contract (stx-transfer? (get collateral loan) tx-sender sender)))
    
    (ok repayment-amount)
  )
)

;; Claim interest earned from funded loans
(define-public (claim-loan-earnings (loan-id uint))
  (let (
    (sender tx-sender)
    (loan (unwrap! (map-get? loans { loan-id: loan-id }) err-not-found))
    (lender-info (unwrap! (map-get? loan-lenders { loan-id: loan-id, lender: sender }) err-not-found))
  )
    (asserts! (get is-repaid loan) err-loan-not-active)
    (asserts! (not (get claimed lender-info)) err-loan-active)
    
    (let (
      (earnings (calculate-lender-earnings loan-id sender))
    )
      ;; Mark as claimed
      (map-set loan-lenders
        { loan-id: loan-id, lender: sender }
        (merge lender-info { claimed: true })
      )
      
      ;; Transfer earnings to lender
      (try! (as-contract (stx-transfer? earnings tx-sender sender)))
      
      (ok earnings)
    )
  )
)

;; Withdraw from retirement account (with early withdrawal penalty)
(define-public (withdraw (amount uint))
  (let (
    (sender tx-sender)
    (user-account (unwrap! (map-get? user-accounts { user: sender }) err-not-found))
    (current-block block-height)
    (lock-end-block (+ (get deposit-block user-account) (get lock-duration user-account)))
  )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount (get balance user-account)) err-insufficient-balance)
    
    (let (
      (withdrawal-amount (if (< current-block lock-end-block)
                          ;; Early withdrawal penalty (10%)
                          (/ (* amount u90) u100)
                          amount))
    )
      ;; Update user account
      (map-set user-accounts
        { user: sender }
        (merge user-account { balance: (- (get balance user-account) amount) })
      )
      
      ;; Transfer withdrawal amount
      (try! (as-contract (stx-transfer? withdrawal-amount tx-sender sender)))
      
      (ok withdrawal-amount)
    )
  )
)

;; read only functions

;; Get user account information
(define-read-only (get-user-account (user principal))
  (map-get? user-accounts { user: user })
)

;; Get loan information
(define-read-only (get-loan (loan-id uint))
  (map-get? loans { loan-id: loan-id })
)

;; Calculate interest rate for retirement account based on lock duration
(define-read-only (calculate-retirement-interest-rate (lock-duration uint))
  (if (is-eq lock-duration long-term-blocks)
    (+ base-interest-rate long-term-bonus)
    (if (is-eq lock-duration medium-term-blocks)
      (+ base-interest-rate medium-term-bonus)
      (+ base-interest-rate short-term-bonus)
    )
  )
)

;; Calculate loan interest rate based on duration
(define-read-only (calculate-loan-interest-rate (duration-blocks uint))
  (if (> duration-blocks long-term-blocks)
    u800  ;; 8% for very long loans
    (if (> duration-blocks medium-term-blocks)
      u600  ;; 6% for medium loans
      u400  ;; 4% for short loans
    )
  )
)

;; Calculate total repayment amount for a loan
(define-read-only (calculate-repayment-amount (loan-id uint))
  (match (map-get? loans { loan-id: loan-id })
    loan (let (
           (principal-amount (get amount loan))
           (interest-rate (get interest-rate loan))
           (duration-blocks (get duration-blocks loan))
         )
         ;; Simple interest calculation
         (+ principal-amount 
            (/ (* principal-amount interest-rate duration-blocks) 
               (* u10000 u52560)))) ;; Normalize to yearly rate
    u0
  )
)

;; Calculate earnings for a lender on a specific loan
(define-read-only (calculate-lender-earnings (loan-id uint) (lender principal))
  (match (map-get? loan-lenders { loan-id: loan-id, lender: lender })
    lender-info (match (map-get? loans { loan-id: loan-id })
                  loan (let (
                         (amount-lent (get amount-lent lender-info))
                         (total-loan-amount (get amount loan))
                         (total-repayment (calculate-repayment-amount loan-id))
                         (total-interest (- total-repayment (get amount loan)))
                         (protocol-fee (/ (* total-interest (var-get protocol-fee-rate)) u10000))
                         (net-interest (- total-interest protocol-fee))
                       )
                       ;; Proportional share of interest based on amount lent
                       (+ amount-lent (/ (* net-interest amount-lent) total-loan-amount))
                       )
                  u0)
    u0
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-deposits: (var-get total-deposits),
    total-loans: (var-get total-loans),
    next-loan-id: (var-get next-loan-id),
    protocol-fee-rate: (var-get protocol-fee-rate)
  }
)

;; private functions

;; Only owner can update protocol fee
(define-public (set-protocol-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set protocol-fee-rate new-fee)
    (ok new-fee)
  )
)
