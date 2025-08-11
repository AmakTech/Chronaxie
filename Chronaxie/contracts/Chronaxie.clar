;; Chronaxie - Solstice Staking Protocol
;; Automated property rental income distribution with cyclical rewards
;; Subsidiary contract to FractionFlow AMM for fractional real estate shares
;; Built on Stacks blockchain with time-based reward mechanisms

;; Contract constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u300))
(define-constant ERR_INVALID_PROPERTY (err u301))
(define-constant ERR_INSUFFICIENT_STAKE (err u302))
(define-constant ERR_STAKING_PERIOD_ACTIVE (err u303))
(define-constant ERR_NO_REWARDS_AVAILABLE (err u304))
(define-constant ERR_INVALID_AMOUNT (err u305))
(define-constant ERR_PROPERTY_NOT_FOUND (err u306))
(define-constant ERR_STAKER_NOT_FOUND (err u307))
(define-constant ERR_CHRONAXIE_NOT_MET (err u308))
(define-constant ERR_SOLSTICE_LOCKED (err u309))
(define-constant ERR_INSUFFICIENT_REWARDS (err u310))
(define-constant ERR_INVALID_DURATION (err u311))

;; Time constants (Solstice-based cycles)
(define-constant CHRONAXIE_THRESHOLD u144) ;; Blocks (~24 hours on Stacks)
(define-constant SOLSTICE_CYCLE u52560) ;; Blocks (~1 year cycle)
(define-constant EQUINOX_PERIOD u26280) ;; Half-year periods
(define-constant LUNAR_MONTH u4380) ;; Monthly distribution cycles
(define-constant MIN_STAKE_DURATION u1008) ;; Minimum 1 week stake
(define-constant MAX_MULTIPLIER u3000) ;; 30x max reward multiplier

;; Precision and calculation constants
(define-constant PRECISION u1000000)
(define-constant BASE_ANNUAL_YIELD u800) ;; 8% base annual yield
(define-constant SOLSTICE_BONUS u500) ;; 5% bonus during solstice periods
(define-constant EQUINOX_BONUS u300) ;; 3% bonus during equinox periods

;; Data variables
(define-data-var total-staked-properties uint u0)
(define-data-var total-distributed-rewards uint u0)
(define-data-var current-solstice-period uint u0)
(define-data-var protocol-inception-height uint u0)
(define-data-var emergency-pause bool false)

;; Property staking pools
(define-map property-pools
  { property-id: uint }
  {
    total-staked: uint,
    total-rewards-pool: uint,
    last-distribution: uint,
    annual-rental-yield: uint,
    property-value: uint,
    staking-multiplier: uint,
    is-active: bool,
    created-at: uint,
    solstice-bonus-active: bool
  }
)

;; Individual staker positions
(define-map staker-positions
  { property-id: uint, staker: principal }
  {
    staked-amount: uint,
    stake-start-height: uint,
    last-claim-height: uint,
    accumulated-rewards: uint,
    chronaxie-cycles-completed: uint,
    solstice-participation: uint,
    total-claimed: uint
  }
)

;; Solstice period tracking
(define-map solstice-periods
  { period-id: uint }
  {
    start-height: uint,
    end-height: uint,
    bonus-rate: uint,
    total-participants: uint,
    period-type: (string-ascii 20) ;; "winter-solstice", "summer-solstice", "vernal-equinox", "autumnal-equinox"
  }
)

;; Property rental income tracking
(define-map rental-income-history
  { property-id: uint, period: uint }
  {
    income-amount: uint,
    distribution-height: uint,
    participants-count: uint,
    avg-stake-duration: uint
  }
)

;; Chronaxie reward calculations
(define-map chronaxie-multipliers
  { cycles-completed: uint }
  { reward-multiplier: uint }
)

;; Helper functions for time calculations
(define-read-only (get-current-solstice-period)
  (let ((inception (var-get protocol-inception-height)))
    (if (> inception u0)
      (/ (- stacks-block-height inception) SOLSTICE_CYCLE)
      u0
    )
  )
)

(define-read-only (get-blocks-since-inception)
  (let ((inception (var-get protocol-inception-height)))
    (if (> inception u0)
      (- stacks-block-height inception)
      u0
    )
  )
)

(define-read-only (is-solstice-period)
  (let ((period-position (mod (get-blocks-since-inception) SOLSTICE_CYCLE)))
    (or 
      (< period-position CHRONAXIE_THRESHOLD) ;; Winter solstice period
      (and (> period-position (- EQUINOX_PERIOD CHRONAXIE_THRESHOLD)) 
           (< period-position (+ EQUINOX_PERIOD CHRONAXIE_THRESHOLD))) ;; Summer solstice period
    )
  )
)

(define-read-only (calculate-chronaxie-cycles (start-height uint))
  (let ((blocks-elapsed (- stacks-block-height start-height)))
    (/ blocks-elapsed CHRONAXIE_THRESHOLD)
  )
)

(define-read-only (calculate-time-multiplier (cycles-completed uint))
  (if (<= cycles-completed u10)
    (+ u1000 (* cycles-completed u100)) ;; Linear growth for first 10 cycles
    (if (<= cycles-completed u50)
      (+ u2000 (* (- cycles-completed u10) u50)) ;; Slower growth 10-50 cycles
      (+ u4000 (* (- cycles-completed u50) u20)) ;; Minimal growth after 50 cycles
    )
  )
)

;; Administrative functions
(define-public (initialize-protocol)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-eq (var-get protocol-inception-height) u0) ERR_UNAUTHORIZED)
    (var-set protocol-inception-height stacks-block-height)
    
    ;; Initialize first solstice period
    (map-set solstice-periods
      { period-id: u0 }
      {
        start-height: stacks-block-height,
        end-height: (+ stacks-block-height SOLSTICE_CYCLE),
        bonus-rate: SOLSTICE_BONUS,
        total-participants: u0,
        period-type: "winter-solstice"
      }
    )
    
    (ok true)
  )
)

(define-public (create-property-pool
  (property-id uint)
  (initial-rental-yield uint)
  (property-value uint)
  (staking-multiplier uint)
)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (not (var-get emergency-pause)) ERR_UNAUTHORIZED)
    (asserts! (> initial-rental-yield u0) ERR_INVALID_AMOUNT)
    (asserts! (> property-value u0) ERR_INVALID_AMOUNT)
    (asserts! (<= staking-multiplier MAX_MULTIPLIER) ERR_INVALID_AMOUNT)
    
    (map-set property-pools
      { property-id: property-id }
      {
        total-staked: u0,
        total-rewards-pool: u0,
        last-distribution: stacks-block-height,
        annual-rental-yield: initial-rental-yield,
        property-value: property-value,
        staking-multiplier: staking-multiplier,
        is-active: true,
        created-at: stacks-block-height,
        solstice-bonus-active: (is-solstice-period)
      }
    )
    
    (var-set total-staked-properties (+ (var-get total-staked-properties) u1))
    
    (print {
      event: "property-pool-created",
      property-id: property-id,
      rental-yield: initial-rental-yield,
      property-value: property-value,
      solstice-active: (is-solstice-period)
    })
    
    (ok property-id)
  )
)

;; Staking functions
(define-public (stake-property-tokens
  (property-id uint)
  (stake-amount uint)
)
  (let
    (
      (pool-data (unwrap! (map-get? property-pools { property-id: property-id }) ERR_PROPERTY_NOT_FOUND))
      (existing-position (map-get? staker-positions { property-id: property-id, staker: tx-sender }))
      (current-stake (default-to u0 (get staked-amount existing-position)))
    )
    
    (asserts! (not (var-get emergency-pause)) ERR_UNAUTHORIZED)
    (asserts! (get is-active pool-data) ERR_PROPERTY_NOT_FOUND)
    (asserts! (> stake-amount u0) ERR_INVALID_AMOUNT)
    
    ;; Update or create staker position
    (if (is-some existing-position)
      ;; Update existing position
      (let ((position (unwrap-panic existing-position)))
        (map-set staker-positions
          { property-id: property-id, staker: tx-sender }
          (merge position {
            staked-amount: (+ current-stake stake-amount),
            chronaxie-cycles-completed: (calculate-chronaxie-cycles (get stake-start-height position))
          })
        )
      )
      ;; Create new position
      (map-set staker-positions
        { property-id: property-id, staker: tx-sender }
        {
          staked-amount: stake-amount,
          stake-start-height: stacks-block-height,
          last-claim-height: stacks-block-height,
          accumulated-rewards: u0,
          chronaxie-cycles-completed: u0,
          solstice-participation: (if (is-solstice-period) u1 u0),
          total-claimed: u0
        }
      )
    )
    
    ;; Update pool data
    (map-set property-pools
      { property-id: property-id }
      (merge pool-data {
        total-staked: (+ (get total-staked pool-data) stake-amount),
        solstice-bonus-active: (is-solstice-period)
      })
    )
    
    (print {
      event: "tokens-staked",
      property-id: property-id,
      staker: tx-sender,
      amount: stake-amount,
      solstice-period: (is-solstice-period),
      chronaxie-eligible: (>= (calculate-chronaxie-cycles stacks-block-height) u1)
    })
    
    (ok stake-amount)
  )
)

;; Reward calculation and distribution
(define-read-only (calculate-staker-rewards (property-id uint) (staker principal))
  (match (map-get? staker-positions { property-id: property-id, staker: staker })
    position
    (match (map-get? property-pools { property-id: property-id })
      pool
      (let
        (
          (stake-duration (- stacks-block-height (get stake-start-height position)))
          (chronaxie-cycles (calculate-chronaxie-cycles (get stake-start-height position)))
          (time-multiplier (calculate-time-multiplier chronaxie-cycles))
          (base-reward (/ (* (get staked-amount position) (get annual-rental-yield pool) stake-duration) 
                          (* PRECISION SOLSTICE_CYCLE))) ;; Annualized calculation
          (solstice-bonus (if (get solstice-bonus-active pool) 
                            (/ (* base-reward SOLSTICE_BONUS) u10000) u0))
          (chronaxie-bonus (/ (* base-reward time-multiplier) u10000))
          (total-reward (+ base-reward solstice-bonus chronaxie-bonus))
        )
        (ok {
          base-reward: base-reward,
          solstice-bonus: solstice-bonus,
          chronaxie-bonus: chronaxie-bonus,
          total-reward: total-reward,
          chronaxie-cycles: chronaxie-cycles,
          stake-duration: stake-duration
        })
      )
      ERR_PROPERTY_NOT_FOUND
    )
    ERR_STAKER_NOT_FOUND
  )
)

(define-public (claim-rewards (property-id uint))
  (let
    (
      (pool-data (unwrap! (map-get? property-pools { property-id: property-id }) ERR_PROPERTY_NOT_FOUND))
      (position (unwrap! (map-get? staker-positions { property-id: property-id, staker: tx-sender }) ERR_STAKER_NOT_FOUND))
      (stake-duration (- stacks-block-height (get stake-start-height position)))
      (chronaxie-cycles (calculate-chronaxie-cycles (get stake-start-height position)))
      (reward-calc (unwrap! (calculate-staker-rewards property-id tx-sender) ERR_NO_REWARDS_AVAILABLE))
      (total-reward (get total-reward reward-calc))
    )
    
    (asserts! (not (var-get emergency-pause)) ERR_UNAUTHORIZED)
    (asserts! (get is-active pool-data) ERR_PROPERTY_NOT_FOUND)
    (asserts! (>= stake-duration MIN_STAKE_DURATION) ERR_INVALID_DURATION)
    (asserts! (>= chronaxie-cycles u1) ERR_CHRONAXIE_NOT_MET)
    (asserts! (> total-reward u0) ERR_NO_REWARDS_AVAILABLE)
    (asserts! (>= (get total-rewards-pool pool-data) total-reward) ERR_INSUFFICIENT_REWARDS)
    
    ;; Update staker position
    (map-set staker-positions
      { property-id: property-id, staker: tx-sender }
      (merge position {
        last-claim-height: stacks-block-height,
        accumulated-rewards: (+ (get accumulated-rewards position) total-reward),
        chronaxie-cycles-completed: chronaxie-cycles,
        total-claimed: (+ (get total-claimed position) total-reward)
      })
    )
    
    ;; Update pool data
    (map-set property-pools
      { property-id: property-id }
      (merge pool-data {
        total-rewards-pool: (- (get total-rewards-pool pool-data) total-reward),
        last-distribution: stacks-block-height
      })
    )
    
    ;; Update global statistics
    (var-set total-distributed-rewards (+ (var-get total-distributed-rewards) total-reward))
    
    (print {
      event: "rewards-claimed",
      property-id: property-id,
      staker: tx-sender,
      base-reward: (get base-reward reward-calc),
      solstice-bonus: (get solstice-bonus reward-calc),
      chronaxie-bonus: (get chronaxie-bonus reward-calc),
      total-reward: total-reward,
      chronaxie-cycles: chronaxie-cycles
    })
    
    (ok total-reward)
  )
)

(define-public (unstake-property-tokens
  (property-id uint)
  (unstake-amount uint)
)
  (let
    (
      (pool-data (unwrap! (map-get? property-pools { property-id: property-id }) ERR_PROPERTY_NOT_FOUND))
      (position (unwrap! (map-get? staker-positions { property-id: property-id, staker: tx-sender }) ERR_STAKER_NOT_FOUND))
      (stake-duration (- stacks-block-height (get stake-start-height position)))
      (chronaxie-cycles (calculate-chronaxie-cycles (get stake-start-height position)))
    )
    
    (asserts! (not (var-get emergency-pause)) ERR_UNAUTHORIZED)
    (asserts! (> unstake-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= (get staked-amount position) unstake-amount) ERR_INSUFFICIENT_STAKE)
    (asserts! (>= stake-duration MIN_STAKE_DURATION) ERR_INVALID_DURATION)
    (asserts! (>= chronaxie-cycles u1) ERR_CHRONAXIE_NOT_MET)
    
    ;; Auto-claim any pending rewards before unstaking
    (match (claim-rewards property-id)
      success true
      error true ;; Continue even if no rewards to claim
    )
    
    ;; Update staker position
    (let ((updated-position (unwrap! (map-get? staker-positions { property-id: property-id, staker: tx-sender }) ERR_STAKER_NOT_FOUND)))
      (if (is-eq (get staked-amount updated-position) unstake-amount)
        ;; Remove position entirely
        (map-delete staker-positions { property-id: property-id, staker: tx-sender })
        ;; Reduce stake amount
        (map-set staker-positions
          { property-id: property-id, staker: tx-sender }
          (merge updated-position {
            staked-amount: (- (get staked-amount updated-position) unstake-amount)
          })
        )
      )
    )
    
    ;; Update pool data
    (map-set property-pools
      { property-id: property-id }
      (merge pool-data {
        total-staked: (- (get total-staked pool-data) unstake-amount)
      })
    )
    
    (print {
      event: "tokens-unstaked",
      property-id: property-id,
      staker: tx-sender,
      amount: unstake-amount,
      chronaxie-cycles-completed: chronaxie-cycles
    })
    
    (ok unstake-amount)
  )
)

;; Property management functions
(define-public (distribute-rental-income
  (property-id uint)
  (income-amount uint)
)
  (let ((pool-data (unwrap! (map-get? property-pools { property-id: property-id }) ERR_PROPERTY_NOT_FOUND)))
    
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (not (var-get emergency-pause)) ERR_UNAUTHORIZED)
    (asserts! (> income-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (get is-active pool-data) ERR_PROPERTY_NOT_FOUND)
    
    ;; Add income to rewards pool
    (map-set property-pools
      { property-id: property-id }
      (merge pool-data {
        total-rewards-pool: (+ (get total-rewards-pool pool-data) income-amount),
        last-distribution: stacks-block-height,
        solstice-bonus-active: (is-solstice-period)
      })
    )
    
    ;; Record rental income history
    (let ((current-period (get-current-solstice-period)))
      (map-set rental-income-history
        { property-id: property-id, period: current-period }
        {
          income-amount: income-amount,
          distribution-height: stacks-block-height,
          participants-count: (get total-staked pool-data),
          avg-stake-duration: CHRONAXIE_THRESHOLD ;; Simplified
        }
      )
    )
    
    (print {
      event: "rental-income-distributed",
      property-id: property-id,
      income-amount: income-amount,
      total-rewards-pool: (+ (get total-rewards-pool pool-data) income-amount),
      solstice-active: (is-solstice-period),
      period: (get-current-solstice-period)
    })
    
    (ok income-amount)
  )
)

;; Read-only functions
(define-read-only (get-property-pool (property-id uint))
  (map-get? property-pools { property-id: property-id })
)

(define-read-only (get-staker-position (property-id uint) (staker principal))
  (map-get? staker-positions { property-id: property-id, staker: staker })
)

(define-read-only (get-solstice-info)
  {
    current-period: (get-current-solstice-period),
    is-solstice: (is-solstice-period),
    blocks-since-inception: (get-blocks-since-inception),
    next-solstice-in: (- SOLSTICE_CYCLE (mod (get-blocks-since-inception) SOLSTICE_CYCLE))
  }
)

(define-read-only (get-chronaxie-status (staker principal) (property-id uint))
  (match (map-get? staker-positions { property-id: property-id, staker: staker })
    position
    (let
      (
        (cycles-completed (calculate-chronaxie-cycles (get stake-start-height position)))
        (time-multiplier (calculate-time-multiplier cycles-completed))
        (stake-duration (- stacks-block-height (get stake-start-height position)))
      )
      (ok {
        chronaxie-cycles: cycles-completed,
        time-multiplier: time-multiplier,
        stake-duration: stake-duration,
        chronaxie-eligible: (>= cycles-completed u1),
        blocks-to-next-cycle: (- CHRONAXIE_THRESHOLD (mod stake-duration CHRONAXIE_THRESHOLD))
      })
    )
    ERR_STAKER_NOT_FOUND
  )
)

(define-read-only (get-protocol-stats)
  {
    total-staked-properties: (var-get total-staked-properties),
    total-distributed-rewards: (var-get total-distributed-rewards),
    current-solstice-period: (var-get current-solstice-period),
    protocol-inception-height: (var-get protocol-inception-height),
    current-height: stacks-block-height,
    is-emergency-paused: (var-get emergency-pause)
  }
)

(define-read-only (estimate-rewards
  (property-id uint)
  (staker principal)
  (future-blocks uint)
)
  (match (map-get? staker-positions { property-id: property-id, staker: staker })
    position
    (match (map-get? property-pools { property-id: property-id })
      pool
      (let
        (
          (total-duration (+ (- stacks-block-height (get stake-start-height position)) future-blocks))
          (future-cycles (calculate-chronaxie-cycles (get stake-start-height position)))
          (future-multiplier (calculate-time-multiplier future-cycles))
          (base-reward (/ (* (get staked-amount position) (get annual-rental-yield pool) total-duration) 
                          (* PRECISION SOLSTICE_CYCLE)))
          (chronaxie-bonus (/ (* base-reward future-multiplier) u10000))
          (estimated-total (+ base-reward chronaxie-bonus))
        )
        (ok {
          estimated-base: base-reward,
          estimated-chronaxie-bonus: chronaxie-bonus,
          estimated-total: estimated-total,
          future-cycles: future-cycles,
          future-multiplier: future-multiplier
        })
      )
      ERR_PROPERTY_NOT_FOUND
    )
    ERR_STAKER_NOT_FOUND
  )
)

;; Emergency functions
(define-public (toggle-emergency-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (var-set emergency-pause (not (var-get emergency-pause))))
  )
)

(define-public (update-property-yield
  (property-id uint)
  (new-yield uint)
)
  (let ((pool-data (unwrap! (map-get? property-pools { property-id: property-id }) ERR_PROPERTY_NOT_FOUND)))
    
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> new-yield u0) ERR_INVALID_AMOUNT)
    
    (map-set property-pools
      { property-id: property-id }
      (merge pool-data {
        annual-rental-yield: new-yield
      })
    )
    
    (ok new-yield)
  )
)