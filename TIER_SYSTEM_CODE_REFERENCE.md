# Tiered Membership System - Complete Code Reference

## Error Constants

```clarity
(define-constant ERR_TIER_NOT_FOUND (err u111))
(define-constant ERR_INVALID_TIER_CONFIG (err u112))
```

## Data Structures

### Tier Configurations Map
```clarity
(define-map tier-configurations
  {pool-id: uint, tier-level: uint}
  {
    min-deposit: uint,
    fee-percentage: uint,
    interest-multiplier: uint
  })
```

### Participant Tiers Map
```clarity
(define-map participant-tiers
  {pool-id: uint, participant: principal}
  uint)
```

## Read-Only Functions

### get-tier-configuration
```clarity
(define-read-only (get-tier-configuration (pool-id uint) (tier-level uint))
  (map-get? tier-configurations {pool-id: pool-id, tier-level: tier-level}))
```

### get-participant-tier
```clarity
(define-read-only (get-participant-tier (pool-id uint) (participant principal))
  (default-to u0 (map-get? participant-tiers {pool-id: pool-id, participant: participant})))
```

### calculate-tier-from-deposit
```clarity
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
```

### get-tier-fee
```clarity
(define-read-only (get-tier-fee (pool-id uint) (tier-level uint))
  (match (get-tier-configuration pool-id tier-level)
    tier-data (ok (get fee-percentage tier-data))
    (err ERR_TIER_NOT_FOUND)))
```

### get-tier-interest-multiplier
```clarity
(define-read-only (get-tier-interest-multiplier (pool-id uint) (tier-level uint))
  (match (get-tier-configuration pool-id tier-level)
    tier-data (ok (get interest-multiplier tier-data))
    (err ERR_TIER_NOT_FOUND)))
```

## Public Functions

### configure-tier
```clarity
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
```

### update-participant-tier
```clarity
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
```

### apply-tier-fee
```clarity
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
```

## Integration Points

All tier functions integrate seamlessly with existing contract functions:
- `get-pool-info`: Validates pool existence
- `get-participant-deposit`: Retrieves participant deposit data
- `participant-deposits`: Updated when fees are applied
- `pools`: Updated with fee amounts

