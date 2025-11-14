;; Live Betting Pool with Dynamic Odds
;; Multi-outcome betting with automated odds calculation and instant settlement

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-not-found (err u301))
(define-constant err-already-exists (err u302))
(define-constant err-pool-closed (err u303))
(define-constant err-insufficient-funds (err u304))
(define-constant err-invalid-outcome (err u305))
(define-constant err-already-settled (err u306))
(define-constant err-not-settled (err u307))
(define-constant err-paused (err u308))

;; Minimum bet amount
(define-constant min-bet u1000000)
(define-constant max-outcomes u10)

;; Data structures
(define-map betting-pools
    { pool-id: uint }
    {
        event-name: (string-ascii 100),
        description: (string-ascii 200),
        start-block: uint,
        end-block: uint,
        settlement-block: uint,
        total-staked: uint,
        outcome-count: uint,
        winning-outcome: (optional uint),
        settled: bool,
        paused: bool,
        oracle: principal,
        creator: principal
    }
)

(define-map outcome-pools
    { pool-id: uint, outcome-id: uint }
    {
        name: (string-ascii 50),
        total-staked: uint,
        bettor-count: uint
    }
)

(define-map user-stakes
    { pool-id: uint, outcome-id: uint, bettor: principal }
    {
        amount: uint,
        stake-block: uint,
        claimed: bool
    }
)

(define-map user-pool-totals
    { pool-id: uint, bettor: principal }
    {
        total-staked: uint,
        outcomes-bet: (list 10 uint)
    }
)

(define-data-var pool-nonce uint u0)
(define-data-var paused bool false)

;; Private helper to initialize a single outcome
(define-private (init-outcome (outcome-data {pool-id: uint, name: (string-ascii 50), index: uint}))
    (begin
        (map-set outcome-pools 
            { pool-id: (get pool-id outcome-data), outcome-id: (get index outcome-data) }
            {
                name: (get name outcome-data),
                total-staked: u0,
                bettor-count: u0
            }
        )
        true
    )
)

;; Public functions
(define-public (create-pool (event-name (string-ascii 100)) (description (string-ascii 200))
                           (end-block uint) (settlement-block uint) (outcome-count uint)
                           (outcome-names (list 10 (string-ascii 50))) (oracle principal))
    (let (
        (pool-id (+ (var-get pool-nonce) u1))
        (start-block block-height)
        (validated-event-name event-name)
        (validated-description description)
        (validated-oracle oracle)
    )
        (asserts! (not (var-get paused)) err-paused)
        (asserts! (> end-block start-block) err-pool-closed)
        (asserts! (> settlement-block end-block) err-pool-closed)
        (asserts! (and (> outcome-count u1) (<= outcome-count max-outcomes)) err-invalid-outcome)
        (asserts! (is-eq (len outcome-names) outcome-count) err-invalid-outcome)
        (asserts! (> (len validated-event-name) u0) err-invalid-outcome)
        (asserts! (> (len validated-description) u0) err-invalid-outcome)
        
        (map-set betting-pools { pool-id: pool-id }
            {
                event-name: validated-event-name,
                description: validated-description,
                start-block: start-block,
                end-block: end-block,
                settlement-block: settlement-block,
                total-staked: u0,
                outcome-count: outcome-count,
                winning-outcome: none,
                settled: false,
                paused: false,
                oracle: validated-oracle,
                creator: tx-sender
            }
        )
        
        (if (>= outcome-count u1) (init-outcome {pool-id: pool-id, name: (unwrap-panic (element-at outcome-names u0)), index: u0}) true)
        (if (>= outcome-count u2) (init-outcome {pool-id: pool-id, name: (unwrap-panic (element-at outcome-names u1)), index: u1}) true)
        (if (>= outcome-count u3) (init-outcome {pool-id: pool-id, name: (unwrap-panic (element-at outcome-names u2)), index: u2}) true)
        (if (>= outcome-count u4) (init-outcome {pool-id: pool-id, name: (unwrap-panic (element-at outcome-names u3)), index: u3}) true)
        (if (>= outcome-count u5) (init-outcome {pool-id: pool-id, name: (unwrap-panic (element-at outcome-names u4)), index: u4}) true)
        (if (>= outcome-count u6) (init-outcome {pool-id: pool-id, name: (unwrap-panic (element-at outcome-names u5)), index: u5}) true)
        (if (>= outcome-count u7) (init-outcome {pool-id: pool-id, name: (unwrap-panic (element-at outcome-names u6)), index: u6}) true)
        (if (>= outcome-count u8) (init-outcome {pool-id: pool-id, name: (unwrap-panic (element-at outcome-names u7)), index: u7}) true)
        (if (>= outcome-count u9) (init-outcome {pool-id: pool-id, name: (unwrap-panic (element-at outcome-names u8)), index: u8}) true)
        (if (>= outcome-count u10) (init-outcome {pool-id: pool-id, name: (unwrap-panic (element-at outcome-names u9)), index: u9}) true)
        
        (var-set pool-nonce pool-id)
        (ok pool-id)
    )
)

(define-public (place-stake (pool-id uint) (outcome-id uint) (amount uint))
    (let (
        (pool (unwrap! (map-get? betting-pools { pool-id: pool-id }) err-not-found))
        (outcome (unwrap! (map-get? outcome-pools { pool-id: pool-id, outcome-id: outcome-id }) err-not-found))
        (existing-stake (map-get? user-stakes { pool-id: pool-id, outcome-id: outcome-id, bettor: tx-sender }))
        (user-total (default-to { total-staked: u0, outcomes-bet: (list) } 
                    (map-get? user-pool-totals { pool-id: pool-id, bettor: tx-sender })))
        (validated-pool-id pool-id)
        (validated-outcome-id outcome-id)
    )
        (asserts! (not (var-get paused)) err-paused)
        (asserts! (not (get paused pool)) err-pool-closed)
        (asserts! (<= block-height (get end-block pool)) err-pool-closed)
        (asserts! (< validated-outcome-id (get outcome-count pool)) err-invalid-outcome)
        (asserts! (>= amount min-bet) err-insufficient-funds)
        
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        (let ((current-stake (match existing-stake
                stake-data (get amount stake-data)
                u0)))
            (map-set user-stakes { pool-id: validated-pool-id, outcome-id: validated-outcome-id, bettor: tx-sender }
                {
                    amount: (+ current-stake amount),
                    stake-block: block-height,
                    claimed: false
                }
            )
        )
        
        (map-set outcome-pools { pool-id: validated-pool-id, outcome-id: validated-outcome-id }
            (merge outcome {
                total-staked: (+ (get total-staked outcome) amount),
                bettor-count: (if (is-none existing-stake) (+ (get bettor-count outcome) u1) (get bettor-count outcome))
            })
        )
        
        (map-set betting-pools { pool-id: validated-pool-id }
            (merge pool { total-staked: (+ (get total-staked pool) amount) })
        )
        
        (map-set user-pool-totals { pool-id: validated-pool-id, bettor: tx-sender }
            { 
                total-staked: (+ (get total-staked user-total) amount),
                outcomes-bet: (unwrap-panic (as-max-len? (append (get outcomes-bet user-total) validated-outcome-id) u10))
            }
        )
        (ok true)
    )
)

(define-public (settle-pool (pool-id uint) (winning-outcome uint))
    (let (
        (pool (unwrap! (map-get? betting-pools { pool-id: pool-id }) err-not-found))
        (validated-pool-id pool-id)
    )
        (asserts! (is-eq tx-sender (get oracle pool)) err-owner-only)
        (asserts! (not (get settled pool)) err-already-settled)
        (asserts! (>= block-height (get settlement-block pool)) err-pool-closed)
        (asserts! (< winning-outcome (get outcome-count pool)) err-invalid-outcome)
        
        (map-set betting-pools { pool-id: validated-pool-id }
            (merge pool { 
                settled: true, 
                winning-outcome: (some winning-outcome)
            })
        )
        (ok true)
    )
)

(define-public (claim-winnings (pool-id uint) (outcome-id uint))
    (let (
        (pool (unwrap! (map-get? betting-pools { pool-id: pool-id }) err-not-found))
        (stake (unwrap! (map-get? user-stakes { pool-id: pool-id, outcome-id: outcome-id, bettor: tx-sender }) err-not-found))
        (winning-outcome (unwrap! (get winning-outcome pool) err-not-settled))
        (winning-pool (unwrap! (map-get? outcome-pools { pool-id: pool-id, outcome-id: winning-outcome }) err-not-found))
        (validated-pool-id pool-id)
        (validated-outcome-id outcome-id)
    )
        (asserts! (get settled pool) err-not-settled)
        (asserts! (not (get claimed stake)) err-already-exists)
        (asserts! (is-eq validated-outcome-id winning-outcome) err-invalid-outcome)
        
        (let (
            (stake-amount (get amount stake))
            (total-pool (get total-staked pool))
            (winner-pool (get total-staked winning-pool))
            (payout (if (> winner-pool u0) (/ (* stake-amount total-pool) winner-pool) u0))
        )
            (map-set user-stakes { pool-id: validated-pool-id, outcome-id: validated-outcome-id, bettor: tx-sender }
                (merge stake { claimed: true })
            )
            (if (> payout u0)
                (as-contract (stx-transfer? payout tx-sender tx-sender))
                (ok true)
            )
        )
    )
)

(define-public (pause-pool (pool-id uint))
    (let (
        (pool (unwrap! (map-get? betting-pools { pool-id: pool-id }) err-not-found))
        (validated-pool-id pool-id)
    )
        (asserts! (is-eq tx-sender (get creator pool)) err-owner-only)
        (asserts! (not (get settled pool)) err-already-settled)
        (map-set betting-pools { pool-id: validated-pool-id }
            (merge pool { paused: true })
        )
        (ok true)
    )
)

(define-public (unpause-pool (pool-id uint))
    (let (
        (pool (unwrap! (map-get? betting-pools { pool-id: pool-id }) err-not-found))
        (validated-pool-id pool-id)
    )
        (asserts! (is-eq tx-sender (get creator pool)) err-owner-only)
        (map-set betting-pools { pool-id: validated-pool-id }
            (merge pool { paused: false })
        )
        (ok true)
    )
)

(define-public (emergency-pause)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set paused true)
        (ok true)
    )
)

(define-public (emergency-unpause)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set paused false)
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-pool (pool-id uint))
    (map-get? betting-pools { pool-id: pool-id })
)

(define-read-only (get-outcome (pool-id uint) (outcome-id uint))
    (map-get? outcome-pools { pool-id: pool-id, outcome-id: outcome-id })
)

(define-read-only (get-user-stake (pool-id uint) (outcome-id uint) (bettor principal))
    (map-get? user-stakes { pool-id: pool-id, outcome-id: outcome-id, bettor: bettor })
)

(define-read-only (get-user-total (pool-id uint) (bettor principal))
    (map-get? user-pool-totals { pool-id: pool-id, bettor: bettor })
)

(define-read-only (calculate-odds (pool-id uint) (outcome-id uint))
    (let (
        (pool (unwrap! (map-get? betting-pools { pool-id: pool-id }) err-not-found))
        (outcome (unwrap! (map-get? outcome-pools { pool-id: pool-id, outcome-id: outcome-id }) err-not-found))
        (total (get total-staked pool))
        (outcome-total (get total-staked outcome))
    )
        (if (> outcome-total u0)
            (ok (/ (* total u10000) outcome-total))
            (ok u0)
        )
    )
)

(define-read-only (get-potential-payout (pool-id uint) (outcome-id uint) (bettor principal))
    (let (
        (pool (unwrap! (map-get? betting-pools { pool-id: pool-id }) err-not-found))
        (outcome (unwrap! (map-get? outcome-pools { pool-id: pool-id, outcome-id: outcome-id }) err-not-found))
        (stake (unwrap! (map-get? user-stakes { pool-id: pool-id, outcome-id: outcome-id, bettor: bettor }) err-not-found))
        (total-pool (get total-staked pool))
        (outcome-pool (get total-staked outcome))
        (stake-amount (get amount stake))
    )
        (if (> outcome-pool u0)
            (ok (/ (* stake-amount total-pool) outcome-pool))
            (ok u0)
        )
    )
)

(define-read-only (is-paused)
    (ok (var-get paused))
)

(define-read-only (get-pool-count)
    (ok (var-get pool-nonce))
)