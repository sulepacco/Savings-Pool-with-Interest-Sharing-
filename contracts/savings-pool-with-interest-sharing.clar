(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INSUFFICIENT_BALANCE (err u101))
(define-constant ERR_POOL_NOT_ACTIVE (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_NO_DEPOSIT_FOUND (err u104))
(define-constant ERR_WITHDRAWAL_TOO_EARLY (err u105))
(define-constant ERR_POOL_ALREADY_EXISTS (err u106))
(define-constant ERR_POOL_NOT_FOUND (err u107))
(define-constant ERR_MINIMUM_DEPOSIT_NOT_MET (err u108))
(define-constant ERR_AUTO_COMPOUND_NOT_ENABLED (err u109))
(define-constant ERR_COMPOUND_TOO_EARLY (err u110))
(define-constant ERR_TIER_NOT_FOUND (err u111))
(define-constant ERR_INVALID_TIER_CONFIG (err u112))
(define-constant ERR_RECIPIENT_HAS_DEPOSIT (err u113))
(define-constant ERR_SAME_OWNER (err u113))

(define-constant MINIMUM_DEPOSIT u1000000)
(define-constant INTEREST_RATE_BASIS_POINTS u500)
(define-constant LOCK_PERIOD_BLOCKS u1440)

(define-data-var next-pool-id uint u1)
(define-data-var total-pools uint u0)

(define-map pools 
  uint 
  {
    creator: principal,
    total-balance: uint,
    total-participants: uint,
    interest-balance: uint,
    is-active: bool,
    created-at-block: uint,
    minimum-deposit: uint,
    lock-period: uint
  })

(define-map participant-deposits 
  {pool-id: uint, participant: principal}
  {
    amount: uint,
    deposited-at-block: uint,
    last-claim-block: uint
  })

(define-map pool-participants
  {pool-id: uint, participant: principal}
  bool)

(define-map auto-compound-settings
  {pool-id: uint, participant: principal}
  {
    enabled: bool,
    interval-blocks: uint,
    last-compound-block: uint,
    total-compounds: uint
  })

(define-map tier-configurations
  {pool-id: uint, tier-level: uint}
  {
    min-deposit: uint,
    fee-percentage: uint,
    interest-multiplier: uint
  })

(define-map participant-tiers
  {pool-id: uint, participant: principal}
  uint)

(define-read-only (get-pool-info (pool-id uint))
  (map-get? pools pool-id))

(define-read-only (get-participant-deposit (pool-id uint) (participant principal))
  (map-get? participant-deposits {pool-id: pool-id, participant: participant}))

(define-read-only (get-total-pools)
  (var-get total-pools))

(define-read-only (get-next-pool-id)
  (var-get next-pool-id))

(define-read-only (calculate-interest-share (pool-id uint) (participant principal))
  (let (
    (pool-data (unwrap! (get-pool-info pool-id) (err u0)))
    (deposit-data (unwrap! (get-participant-deposit pool-id participant) (err u0)))
    (total-balance (get total-balance pool-data))
    (interest-balance (get interest-balance pool-data))
    (participant-balance (get amount deposit-data))
  )
  (if (> total-balance u0)
    (ok (/ (* interest-balance participant-balance) total-balance))
    (ok u0))))

(define-read-only (get-pool-participants-count (pool-id uint))
  (match (get-pool-info pool-id)
    pool-data (ok (get total-participants pool-data))
    (err ERR_POOL_NOT_FOUND)))

(define-read-only (is-participant (pool-id uint) (participant principal))
  (default-to false (map-get? pool-participants {pool-id: pool-id, participant: participant})))

(define-public (create-pool (minimum-deposit uint) (lock-period uint))
  (let (
    (pool-id (var-get next-pool-id))
  )
  (asserts! (>= minimum-deposit MINIMUM_DEPOSIT) ERR_INVALID_AMOUNT)
  (asserts! (> lock-period u0) ERR_INVALID_AMOUNT)
  
  (map-set pools pool-id {
    creator: tx-sender,
    total-balance: u0,
    total-participants: u0,
    interest-balance: u0,
    is-active: true,
    created-at-block: stacks-block-height,
    minimum-deposit: minimum-deposit,
    lock-period: lock-period
  })
  
  (var-set next-pool-id (+ pool-id u1))
  (var-set total-pools (+ (var-get total-pools) u1))
  
  (ok pool-id)))

(define-public (join-pool (pool-id uint) (amount uint))
  (let (
    (pool-data (unwrap! (get-pool-info pool-id) ERR_POOL_NOT_FOUND))
    (existing-deposit (get-participant-deposit pool-id tx-sender))
  )
  (asserts! (get is-active pool-data) ERR_POOL_NOT_ACTIVE)
  (asserts! (>= amount (get minimum-deposit pool-data)) ERR_MINIMUM_DEPOSIT_NOT_MET)
  (asserts! (> amount u0) ERR_INVALID_AMOUNT)
  
  (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
  
  (match existing-deposit
    current-deposit
    (map-set participant-deposits 
      {pool-id: pool-id, participant: tx-sender}
      {
        amount: (+ (get amount current-deposit) amount),
        deposited-at-block: (get deposited-at-block current-deposit),
        last-claim-block: (get last-claim-block current-deposit)
      })
    (begin
      (map-set participant-deposits 
        {pool-id: pool-id, participant: tx-sender}
        {
          amount: amount,
          deposited-at-block: stacks-block-height,
          last-claim-block: stacks-block-height
        })
      (map-set pool-participants {pool-id: pool-id, participant: tx-sender} true)
      (map-set pools pool-id (merge pool-data {total-participants: (+ (get total-participants pool-data) u1)}))))
  
  (map-set pools pool-id (merge pool-data {total-balance: (+ (get total-balance pool-data) amount)}))
  
  (ok true)))

(define-public (add-interest (pool-id uint) (interest-amount uint))
  (let (
    (pool-data (unwrap! (get-pool-info pool-id) ERR_POOL_NOT_FOUND))
  )
  (asserts! (or (is-eq tx-sender (get creator pool-data)) (is-eq tx-sender CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
  (asserts! (get is-active pool-data) ERR_POOL_NOT_ACTIVE)
  (asserts! (> interest-amount u0) ERR_INVALID_AMOUNT)
  
  (try! (stx-transfer? interest-amount tx-sender (as-contract tx-sender)))
  
  (map-set pools pool-id (merge pool-data {interest-balance: (+ (get interest-balance pool-data) interest-amount)}))
  
  (ok true)))

(define-public (claim-interest (pool-id uint))
  (let (
    (pool-data (unwrap! (get-pool-info pool-id) ERR_POOL_NOT_FOUND))
    (deposit-data (unwrap! (get-participant-deposit pool-id tx-sender) ERR_NO_DEPOSIT_FOUND))
    (interest-share (unwrap! (calculate-interest-share pool-id tx-sender) ERR_INVALID_AMOUNT))
  )
  (asserts! (get is-active pool-data) ERR_POOL_NOT_ACTIVE)
  (asserts! (> interest-share u0) ERR_INSUFFICIENT_BALANCE)
  (asserts! (>= stacks-block-height (+ (get last-claim-block deposit-data) u144)) ERR_WITHDRAWAL_TOO_EARLY)
  
  (try! (as-contract (stx-transfer? interest-share tx-sender tx-sender)))
  
  (map-set participant-deposits 
    {pool-id: pool-id, participant: tx-sender}
    (merge deposit-data {last-claim-block: stacks-block-height}))
  
  (map-set pools pool-id (merge pool-data {interest-balance: (- (get interest-balance pool-data) interest-share)}))
  
  (ok interest-share)))

(define-public (withdraw-deposit (pool-id uint))
  (let (
    (pool-data (unwrap! (get-pool-info pool-id) ERR_POOL_NOT_FOUND))
    (deposit-data (unwrap! (get-participant-deposit pool-id tx-sender) ERR_NO_DEPOSIT_FOUND))
    (deposit-amount (get amount deposit-data))
    (lock-end-block (+ (get deposited-at-block deposit-data) (get lock-period pool-data)))
  )
  (asserts! (>= stacks-block-height lock-end-block) ERR_WITHDRAWAL_TOO_EARLY)
  
  (try! (as-contract (stx-transfer? deposit-amount tx-sender tx-sender)))
  
  (map-delete participant-deposits {pool-id: pool-id, participant: tx-sender})
  (map-delete pool-participants {pool-id: pool-id, participant: tx-sender})
  
  (map-set pools pool-id (merge pool-data {
    total-balance: (- (get total-balance pool-data) deposit-amount),
    total-participants: (- (get total-participants pool-data) u1)
  }))
  
  (ok deposit-amount)))

(define-public (emergency-withdraw (pool-id uint))
  (let (
    (pool-data (unwrap! (get-pool-info pool-id) ERR_POOL_NOT_FOUND))
    (deposit-data (unwrap! (get-participant-deposit pool-id tx-sender) ERR_NO_DEPOSIT_FOUND))
    (deposit-amount (get amount deposit-data))
    (penalty-amount (/ (* deposit-amount u10) u100))
    (withdrawal-amount (- deposit-amount penalty-amount))
  )
  (asserts! (get is-active pool-data) ERR_POOL_NOT_ACTIVE)
  
  (try! (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender)))
  
  (map-delete participant-deposits {pool-id: pool-id, participant: tx-sender})
  (map-delete pool-participants {pool-id: pool-id, participant: tx-sender})
  
  (map-set pools pool-id (merge pool-data {
    total-balance: (- (get total-balance pool-data) deposit-amount),
    total-participants: (- (get total-participants pool-data) u1),
    interest-balance: (+ (get interest-balance pool-data) penalty-amount)
  }))
  
  (ok withdrawal-amount)))

(define-public (close-pool (pool-id uint))
  (let (
    (pool-data (unwrap! (get-pool-info pool-id) ERR_POOL_NOT_FOUND))
  )
  (asserts! (is-eq tx-sender (get creator pool-data)) ERR_NOT_AUTHORIZED)
  (asserts! (get is-active pool-data) ERR_POOL_NOT_ACTIVE)
  (asserts! (is-eq (get total-participants pool-data) u0) ERR_INVALID_AMOUNT)
  
  (map-set pools pool-id (merge pool-data {is-active: false}))
  
  (if (> (get interest-balance pool-data) u0)
    (try! (as-contract (stx-transfer? (get interest-balance pool-data) tx-sender (get creator pool-data))))
    true)
  
  (ok true)))

(define-public (distribute-yield (pool-id uint))
  (let (
    (pool-data (unwrap! (get-pool-info pool-id) ERR_POOL_NOT_FOUND))
    (total-balance (get total-balance pool-data))
    (yield-amount (/ (* total-balance INTEREST_RATE_BASIS_POINTS) u10000))
  )
  (asserts! (or (is-eq tx-sender (get creator pool-data)) (is-eq tx-sender CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
  (asserts! (get is-active pool-data) ERR_POOL_NOT_ACTIVE)
  (asserts! (> total-balance u0) ERR_INVALID_AMOUNT)
  
  (try! (stx-transfer? yield-amount tx-sender (as-contract tx-sender)))
  
  (map-set pools pool-id (merge pool-data {interest-balance: (+ (get interest-balance pool-data) yield-amount)}))
  
  (ok yield-amount)))

(define-read-only (get-participant-total-value (pool-id uint) (participant principal))
  (match (get-participant-deposit pool-id participant)
    deposit-data 
    (match (calculate-interest-share pool-id participant)
      interest-share (ok (+ (get amount deposit-data) interest-share))
      error-val (err u0))
    (err u0)))

(define-read-only (get-pool-apy (pool-id uint))
  (match (get-pool-info pool-id)
    pool-data 
    (let (
      (total-balance (get total-balance pool-data))
      (interest-balance (get interest-balance pool-data))
      (blocks-since-creation (- stacks-block-height (get created-at-block pool-data)))
    )
    (if (and (> total-balance u0) (> blocks-since-creation u0))
      (ok (/ (* (* interest-balance u52560) u10000) (* total-balance blocks-since-creation)))
      (ok u0)))
    (err ERR_POOL_NOT_FOUND)))

(define-read-only (get-contract-balance)
  (stx-get-balance (as-contract tx-sender)))

(define-read-only (get-time-until-unlock (pool-id uint) (participant principal))
  (match (get-participant-deposit pool-id participant)
    deposit-data
    (match (get-pool-info pool-id)
      pool-data
      (let (
        (unlock-block (+ (get deposited-at-block deposit-data) (get lock-period pool-data)))
      )
      (if (>= stacks-block-height unlock-block)
        (ok u0)
        (ok (- unlock-block stacks-block-height))))
      (err ERR_POOL_NOT_FOUND))
    (err ERR_NO_DEPOSIT_FOUND)))

(define-public (update-pool-status (pool-id uint) (active bool))
  (let (
    (pool-data (unwrap! (get-pool-info pool-id) ERR_POOL_NOT_FOUND))
  )
  (asserts! (is-eq tx-sender (get creator pool-data)) ERR_NOT_AUTHORIZED)
  
  (map-set pools pool-id (merge pool-data {is-active: active}))
  
  (ok true)))

(define-read-only (get-pools-by-creator (creator principal))
  (ok (filter is-creator-pool (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10))))

(define-private (is-creator-pool (pool-id uint))
  (match (get-pool-info pool-id)
    pool-data (is-eq (get creator pool-data) tx-sender)
    false))

(define-read-only (get-participant-pools (participant principal))
  (ok (filter is-participant-pool (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10))))

(define-private (is-participant-pool (pool-id uint))
  (is-participant pool-id tx-sender))

(define-public (batch-claim-interest (pool-ids (list 10 uint)))
  (let (
    (results (map claim-interest-internal pool-ids))
  )
  (ok results)))

(define-private (claim-interest-internal (pool-id uint))
  (match (claim-interest pool-id)
    success success
    error u0))

(define-read-only (get-pool-statistics (pool-id uint))
  (match (get-pool-info pool-id)
    pool-data
    (ok {
      total-balance: (get total-balance pool-data),
      total-participants: (get total-participants pool-data),
      interest-balance: (get interest-balance pool-data),
      pool-age-blocks: (- stacks-block-height (get created-at-block pool-data)),
      average-deposit: (if (> (get total-participants pool-data) u0)
        (/ (get total-balance pool-data) (get total-participants pool-data))
        u0)
    })
    (err ERR_POOL_NOT_FOUND)))

(define-public (compound-interest (pool-id uint))
  (let (
    (interest-earned (unwrap! (calculate-interest-share pool-id tx-sender) ERR_INVALID_AMOUNT))
    (pool-data (unwrap! (get-pool-info pool-id) ERR_POOL_NOT_FOUND))
    (deposit-data (unwrap! (get-participant-deposit pool-id tx-sender) ERR_NO_DEPOSIT_FOUND))
  )
  (asserts! (get is-active pool-data) ERR_POOL_NOT_ACTIVE)
  (asserts! (> interest-earned u0) ERR_INSUFFICIENT_BALANCE)
  (asserts! (>= stacks-block-height (+ (get last-claim-block deposit-data) u144)) ERR_WITHDRAWAL_TOO_EARLY)
  
  (map-set participant-deposits 
    {pool-id: pool-id, participant: tx-sender}
    (merge deposit-data {
      amount: (+ (get amount deposit-data) interest-earned),
      last-claim-block: stacks-block-height
    }))
  
  (map-set pools pool-id (merge pool-data {
    total-balance: (+ (get total-balance pool-data) interest-earned),
    interest-balance: (- (get interest-balance pool-data) interest-earned)
  }))
  
  (ok interest-earned)))

(define-read-only (get-auto-compound-settings (pool-id uint) (participant principal))
  (map-get? auto-compound-settings {pool-id: pool-id, participant: participant}))

(define-read-only (is-compound-ready (pool-id uint) (participant principal))
  (match (get-auto-compound-settings pool-id participant)
    settings
    (let (
      (next-compound-block (+ (get last-compound-block settings) (get interval-blocks settings)))
    )
    (and (get enabled settings) (>= stacks-block-height next-compound-block)))
    false))

(define-public (enable-auto-compound (pool-id uint) (interval-blocks uint))
  (let (
    (pool-data (unwrap! (get-pool-info pool-id) ERR_POOL_NOT_FOUND))
    (deposit-data (unwrap! (get-participant-deposit pool-id tx-sender) ERR_NO_DEPOSIT_FOUND))
  )
  (asserts! (get is-active pool-data) ERR_POOL_NOT_ACTIVE)
  (asserts! (>= interval-blocks u144) ERR_INVALID_AMOUNT)
  
  (map-set auto-compound-settings 
    {pool-id: pool-id, participant: tx-sender}
    {
      enabled: true,
      interval-blocks: interval-blocks,
      last-compound-block: stacks-block-height,
      total-compounds: u0
    })
  
  (ok true)))

(define-public (disable-auto-compound (pool-id uint))
  (let (
    (settings (unwrap! (get-auto-compound-settings pool-id tx-sender) ERR_AUTO_COMPOUND_NOT_ENABLED))
  )
  (map-set auto-compound-settings 
    {pool-id: pool-id, participant: tx-sender}
    (merge settings {enabled: false}))
  
  (ok true)))

(define-public (execute-auto-compound (pool-id uint) (participant principal))
  (let (
    (settings (unwrap! (get-auto-compound-settings pool-id participant) ERR_AUTO_COMPOUND_NOT_ENABLED))
    (pool-data (unwrap! (get-pool-info pool-id) ERR_POOL_NOT_FOUND))
    (deposit-data (unwrap! (get-participant-deposit pool-id participant) ERR_NO_DEPOSIT_FOUND))
    (interest-earned (unwrap! (calculate-interest-share pool-id participant) ERR_INVALID_AMOUNT))
    (next-compound-block (+ (get last-compound-block settings) (get interval-blocks settings)))
  )
  (asserts! (get enabled settings) ERR_AUTO_COMPOUND_NOT_ENABLED)
  (asserts! (get is-active pool-data) ERR_POOL_NOT_ACTIVE)
  (asserts! (>= stacks-block-height next-compound-block) ERR_COMPOUND_TOO_EARLY)
  (asserts! (> interest-earned u0) ERR_INSUFFICIENT_BALANCE)
  (asserts! (>= stacks-block-height (+ (get last-claim-block deposit-data) u144)) ERR_WITHDRAWAL_TOO_EARLY)
  
  (map-set participant-deposits 
    {pool-id: pool-id, participant: participant}
    (merge deposit-data {
      amount: (+ (get amount deposit-data) interest-earned),
      last-claim-block: stacks-block-height
    }))
  
  (map-set pools pool-id (merge pool-data {
    total-balance: (+ (get total-balance pool-data) interest-earned),
    interest-balance: (- (get interest-balance pool-data) interest-earned)
  }))
  
  (map-set auto-compound-settings 
    {pool-id: pool-id, participant: participant}
    (merge settings {
      last-compound-block: stacks-block-height,
      total-compounds: (+ (get total-compounds settings) u1)
    }))
  
  (ok interest-earned)))

(define-public (batch-auto-compound (participants (list 20 {pool-id: uint, participant: principal})))
  (let (
    (results (map execute-auto-compound-internal participants))
  )
  (ok results)))

(define-private (execute-auto-compound-internal (participant-data {pool-id: uint, participant: principal}))
  (match (execute-auto-compound (get pool-id participant-data) (get participant participant-data))
    success success
    error u0))

(define-read-only (get-compound-projection (pool-id uint) (participant principal) (periods uint))
  (let (
    (deposit-data-opt (get-participant-deposit pool-id participant))
    (interest-result (calculate-interest-share pool-id participant))
  )
  (if (and (is-some deposit-data-opt) (is-ok interest-result))
    (let (
      (deposit-data (unwrap-panic deposit-data-opt))
      (current-interest (unwrap-panic interest-result))
      (current-balance (get amount deposit-data))
      (compound-growth (fold calculate-compound-growth 
        (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12) 
        {balance: current-balance, interest: current-interest, remaining: periods}))
    )
    (ok (get balance compound-growth)))
    (err u0))))

(define-private (calculate-compound-growth (iteration uint) (data {balance: uint, interest: uint, remaining: uint}))
  (if (> (get remaining data) u0)
    {
      balance: (+ (get balance data) (get interest data)),
      interest: (get interest data),
      remaining: (- (get remaining data) u1)
    }
    data))

(define-read-only (get-auto-compound-stats (pool-id uint) (participant principal))
  (match (get-auto-compound-settings pool-id participant)
    settings
    (let (
      (next-compound-block (+ (get last-compound-block settings) (get interval-blocks settings)))
      (blocks-until-next (if (>= stacks-block-height next-compound-block) u0 (- next-compound-block stacks-block-height)))
    )
    (ok {
      enabled: (get enabled settings),
      interval-blocks: (get interval-blocks settings),
      total-compounds: (get total-compounds settings),
      last-compound-block: (get last-compound-block settings),
      next-compound-block: next-compound-block,
      blocks-until-next: blocks-until-next,
      is-ready: (is-compound-ready pool-id participant)
    }))
    (err ERR_AUTO_COMPOUND_NOT_ENABLED)))

(define-public (update-compound-interval (pool-id uint) (new-interval uint))
  (let (
    (settings (unwrap! (get-auto-compound-settings pool-id tx-sender) ERR_AUTO_COMPOUND_NOT_ENABLED))
  )
  (asserts! (>= new-interval u144) ERR_INVALID_AMOUNT)
  
  (map-set auto-compound-settings 
    {pool-id: pool-id, participant: tx-sender}
    (merge settings {interval-blocks: new-interval}))
  
  (ok true)))

(define-read-only (get-participants-ready-for-compound (pool-id uint))
  (ok (filter is-ready-for-compound-filter
    (list
      {pool-id: pool-id, participant: tx-sender}
    ))))

(define-private (is-ready-for-compound-filter (participant-data {pool-id: uint, participant: principal}))
  (is-compound-ready (get pool-id participant-data) (get participant participant-data)))

(define-read-only (get-tier-configuration (pool-id uint) (tier-level uint))
  (map-get? tier-configurations {pool-id: pool-id, tier-level: tier-level}))

(define-read-only (get-participant-tier (pool-id uint) (participant principal))
  (default-to u0 (map-get? participant-tiers {pool-id: pool-id, participant: participant})))

(define-read-only (calculate-tier-from-deposit (pool-id uint) (deposit-amount uint))
  (let (
    (tier-4 (get-tier-configuration pool-id u4))
    (tier-3 (get-tier-configuration pool-id u3))
    (tier-2 (get-tier-configuration pool-id u2))
    (tier-1 (get-tier-configuration pool-id u1))
  )
  (if (is-some tier-4)
    (if (>= deposit-amount (get min-deposit (unwrap-panic tier-4)))
      (ok u4)
      (if (is-some tier-3)
        (if (>= deposit-amount (get min-deposit (unwrap-panic tier-3)))
          (ok u3)
          (if (is-some tier-2)
            (if (>= deposit-amount (get min-deposit (unwrap-panic tier-2)))
              (ok u2)
              (if (is-some tier-1)
                (if (>= deposit-amount (get min-deposit (unwrap-panic tier-1)))
                  (ok u1)
                  (ok u0))
                (ok u0)))
            (ok u0)))
        (ok u0)))
    (ok u0))))

(define-read-only (get-tier-fee (pool-id uint) (tier-level uint))
  (match (get-tier-configuration pool-id tier-level)
    tier-data (ok (get fee-percentage tier-data))
    (err ERR_TIER_NOT_FOUND)))

(define-read-only (get-tier-interest-multiplier (pool-id uint) (tier-level uint))
  (match (get-tier-configuration pool-id tier-level)
    tier-data (ok (get interest-multiplier tier-data))
    (err ERR_TIER_NOT_FOUND)))

(define-public (configure-tier (pool-id uint) (tier-level uint) (min-deposit uint) (fee-percentage uint) (interest-multiplier uint))
  (let (
    (pool-data (unwrap! (get-pool-info pool-id) ERR_POOL_NOT_FOUND))
  )
  (asserts! (is-eq tx-sender (get creator pool-data)) ERR_NOT_AUTHORIZED)
  (asserts! (and (>= tier-level u1) (<= tier-level u4)) ERR_INVALID_TIER_CONFIG)
  (asserts! (and (>= fee-percentage u0) (<= fee-percentage u100)) ERR_INVALID_TIER_CONFIG)
  (asserts! (and (>= interest-multiplier u100) (<= interest-multiplier u500)) ERR_INVALID_TIER_CONFIG)

  (map-set tier-configurations
    {pool-id: pool-id, tier-level: tier-level}
    {
      min-deposit: min-deposit,
      fee-percentage: fee-percentage,
      interest-multiplier: interest-multiplier
    })

  (ok true)))

(define-public (update-participant-tier (pool-id uint) (participant principal))
  (let (
    (deposit-data (unwrap! (get-participant-deposit pool-id participant) ERR_NO_DEPOSIT_FOUND))
    (deposit-amount (get amount deposit-data))
    (new-tier (unwrap! (calculate-tier-from-deposit pool-id deposit-amount) ERR_INVALID_TIER_CONFIG))
  )
  (map-set participant-tiers
    {pool-id: pool-id, participant: participant}
    new-tier)

  (ok new-tier)))

(define-public (apply-tier-fee (pool-id uint) (participant principal))
  (let (
    (pool-data (unwrap! (get-pool-info pool-id) ERR_POOL_NOT_FOUND))
    (deposit-data (unwrap! (get-participant-deposit pool-id participant) ERR_NO_DEPOSIT_FOUND))
    (tier-level (get-participant-tier pool-id participant))
    (tier-config (unwrap! (get-tier-configuration pool-id tier-level) ERR_TIER_NOT_FOUND))
    (fee-percentage (get fee-percentage tier-config))
    (deposit-amount (get amount deposit-data))
    (fee-amount (/ (* deposit-amount fee-percentage) u100))
  )
  (asserts! (is-eq tx-sender (get creator pool-data)) ERR_NOT_AUTHORIZED)
  (asserts! (> fee-amount u0) ERR_INVALID_AMOUNT)

  (map-set participant-deposits
    {pool-id: pool-id, participant: participant}
    (merge deposit-data {amount: (- deposit-amount fee-amount)}))

  (map-set pools pool-id (merge pool-data {
    total-balance: (- (get total-balance pool-data) fee-amount),
    interest-balance: (+ (get interest-balance pool-data) fee-amount)
  }))

  (ok fee-amount)))

(define-map claim-delegations
  {pool-id: uint, participant: principal, delegate: principal}
  bool)

(define-read-only (is-authorized-claim-delegate (pool-id uint) (participant principal) (delegate principal))
  (default-to false (map-get? claim-delegations {pool-id: pool-id, participant: participant, delegate: delegate})))

(define-public (authorize-claim-delegate (pool-id uint) (delegate principal))
  (let (
    (deposit-data (unwrap! (get-participant-deposit pool-id tx-sender) ERR_NO_DEPOSIT_FOUND))
  )
  (map-set claim-delegations {pool-id: pool-id, participant: tx-sender, delegate: delegate} true)
  (ok true)))

(define-public (revoke-claim-delegate (pool-id uint) (delegate principal))
  (let (
    (deposit-data (unwrap! (get-participant-deposit pool-id tx-sender) ERR_NO_DEPOSIT_FOUND))
  )
  (map-delete claim-delegations {pool-id: pool-id, participant: tx-sender, delegate: delegate})
  (ok true)))

(define-public (claim-interest-for (pool-id uint) (participant principal))
  (let (
    (pool-data (unwrap! (get-pool-info pool-id) ERR_POOL_NOT_FOUND))
    (deposit-data (unwrap! (get-participant-deposit pool-id participant) ERR_NO_DEPOSIT_FOUND))
    (is-auth (is-authorized-claim-delegate pool-id participant tx-sender))
    (interest-share (unwrap! (calculate-interest-share pool-id participant) ERR_INVALID_AMOUNT))
  )
  (asserts! is-auth ERR_NOT_AUTHORIZED)
  (asserts! (get is-active pool-data) ERR_POOL_NOT_ACTIVE)
  (asserts! (> interest-share u0) ERR_INSUFFICIENT_BALANCE)
  (asserts! (>= stacks-block-height (+ (get last-claim-block deposit-data) u144)) ERR_WITHDRAWAL_TOO_EARLY)
  (try! (as-contract (stx-transfer? interest-share (as-contract tx-sender) participant)))
  (map-set participant-deposits {pool-id: pool-id, participant: participant} (merge deposit-data {last-claim-block: stacks-block-height}))
  (map-set pools pool-id (merge pool-data {interest-balance: (- (get interest-balance pool-data) interest-share)}))
  (ok interest-share)))

(define-public (transfer-position (pool-id uint) (recipient principal))
  (let (
    (pool-data (unwrap! (get-pool-info pool-id) ERR_POOL_NOT_FOUND))
    (sender-deposit (unwrap! (get-participant-deposit pool-id tx-sender) ERR_NO_DEPOSIT_FOUND))
    (sender-tier (get-participant-tier pool-id tx-sender))
  )
  (asserts! (is-none (get-participant-deposit pool-id recipient)) ERR_RECIPIENT_HAS_DEPOSIT)
  (asserts! (not (is-eq tx-sender recipient)) ERR_INVALID_AMOUNT)
  
  (map-set participant-deposits {pool-id: pool-id, participant: recipient} sender-deposit)
  (map-delete participant-deposits {pool-id: pool-id, participant: tx-sender})
  
  (map-set pool-participants {pool-id: pool-id, participant: recipient} true)
  (map-delete pool-participants {pool-id: pool-id, participant: tx-sender})
  
  (if (> sender-tier u0)
    (map-set participant-tiers {pool-id: pool-id, participant: recipient} sender-tier)
    (map-delete participant-tiers {pool-id: pool-id, participant: recipient}))
  (map-delete participant-tiers {pool-id: pool-id, participant: tx-sender})
  
  (map-delete auto-compound-settings {pool-id: pool-id, participant: tx-sender})
  
  (ok true)))
