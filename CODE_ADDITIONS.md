# Tiered Membership System - Code Additions

## Location
File: `contracts/savings-pool-with-interest-sharing.clar`

---

## Addition 1: Error Constants (Lines 13-14)

```clarity
(define-constant ERR_TIER_NOT_FOUND (err u111))
(define-constant ERR_INVALID_TIER_CONFIG (err u112))
```

**Purpose**: Define error codes for tier-related failures

---

## Addition 2: Data Maps (Lines 57-67)

```clarity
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
```

**Purpose**: Store tier configurations and participant tier assignments

---

## Addition 3: Read-Only Functions (Lines 532-571)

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

---

## Addition 4: Public Functions (Lines 573-626)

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

---

## Summary of Changes

| Category | Count | Details |
|----------|-------|---------|
| Error Constants | 2 | ERR_TIER_NOT_FOUND, ERR_INVALID_TIER_CONFIG |
| Data Maps | 2 | tier-configurations, participant-tiers |
| Read-Only Functions | 5 | Configuration queries and tier calculations |
| Public Functions | 3 | Tier management and fee collection |
| **Total Lines Added** | **~113** | Clean, well-structured code |

---

## Integration Notes

- All new code is **additive** (no modifications to existing code)
- All new functions use **existing contract functions** for validation
- All new data structures are **independent** of existing structures
- **No breaking changes** to existing functionality
- **Fully backward compatible** with existing pools

---

## Compilation Result

```
✔ 1 contract checked
```

**Status**: ✅ PASSED - No compilation errors

