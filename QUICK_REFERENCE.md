# Tiered Membership System - Quick Reference Guide

## Feature Name
**Tiered Membership Levels with Dynamic Fee Structure**

## One-Line Summary
Enables pool creators to define membership tiers with customizable deposit requirements, fees, and interest multipliers.

---

## Core Concepts

### What is a Tier?
A membership level defined by:
- **Minimum Deposit**: Threshold to qualify (e.g., 1M STX)
- **Fee Percentage**: Charge to participants (0-100%)
- **Interest Multiplier**: Reward multiplier (100-500 basis points)

### Tier Levels
- **Tier 1**: Bronze (entry level)
- **Tier 2**: Silver (intermediate)
- **Tier 3**: Gold (advanced)
- **Tier 4**: Platinum (premium)

### Tier 0
- Default tier when no configuration exists
- No fees, no multipliers

---

## API Reference

### Configuration Functions

#### configure-tier
**Purpose**: Set up tier parameters
**Caller**: Pool creator only
**Parameters**:
- `pool-id`: Target pool
- `tier-level`: 1-4
- `min-deposit`: Minimum STX required
- `fee-percentage`: 0-100
- `interest-multiplier`: 100-500

**Example**:
```
configure-tier pool-id=1 tier-level=1 min-deposit=1000000 fee-percentage=2 interest-multiplier=100
```

#### update-participant-tier
**Purpose**: Assign participant to appropriate tier
**Caller**: Anyone
**Parameters**:
- `pool-id`: Target pool
- `participant`: Participant address

**Returns**: Assigned tier level

**Example**:
```
update-participant-tier pool-id=1 participant=SP123...
```

#### apply-tier-fee
**Purpose**: Collect tier fee from participant
**Caller**: Pool creator only
**Parameters**:
- `pool-id`: Target pool
- `participant`: Participant address

**Returns**: Fee amount collected

**Example**:
```
apply-tier-fee pool-id=1 participant=SP123...
```

### Query Functions

#### get-tier-configuration
**Returns**: Tier settings (min-deposit, fee-percentage, interest-multiplier)

#### get-participant-tier
**Returns**: Current tier level (0 if unassigned)

#### calculate-tier-from-deposit
**Returns**: Tier level based on deposit amount

#### get-tier-fee
**Returns**: Fee percentage for a tier

#### get-tier-interest-multiplier
**Returns**: Interest multiplier for a tier

---

## Workflow Examples

### Example 1: Basic Setup
```
1. Creator calls: configure-tier pool-id=1 tier-level=1 min-deposit=1000000 fee-percentage=2 interest-multiplier=100
2. Creator calls: configure-tier pool-id=1 tier-level=2 min-deposit=5000000 fee-percentage=1 interest-multiplier=150
3. Participant joins with 6M STX
4. Creator calls: update-participant-tier pool-id=1 participant=<addr>
   → Returns: 2 (Tier 2)
5. Creator calls: apply-tier-fee pool-id=1 participant=<addr>
   → Returns: 60000 (1% of 6M)
```

### Example 2: Premium Tier
```
1. Creator configures 4 tiers:
   - Tier 1: 1M STX, 3% fee, 100x multiplier
   - Tier 2: 5M STX, 2% fee, 150x multiplier
   - Tier 3: 10M STX, 1% fee, 200x multiplier
   - Tier 4: 25M STX, 0% fee, 250x multiplier

2. Participant deposits 30M STX
3. Creator updates tier → Tier 4 (no fee)
4. Participant gets 250x interest multiplier
```

### Example 3: Fee-Free Tier
```
1. Creator configures:
   - Tier 1: 1M STX, 5% fee, 100x multiplier
   - Tier 2: 10M STX, 0% fee, 200x multiplier

2. Participant deposits 10M STX
3. Creator updates tier → Tier 2
4. Creator applies fee → 0 (no fee for Tier 2)
```

---

## Error Codes

| Code | Constant | Meaning |
|------|----------|---------|
| u111 | ERR_TIER_NOT_FOUND | Tier configuration doesn't exist |
| u112 | ERR_INVALID_TIER_CONFIG | Invalid tier parameters |
| u100 | ERR_NOT_AUTHORIZED | Caller not authorized |
| u104 | ERR_NO_DEPOSIT_FOUND | Participant has no deposit |
| u107 | ERR_POOL_NOT_FOUND | Pool doesn't exist |
| u103 | ERR_INVALID_AMOUNT | Invalid amount (e.g., zero fee) |

---

## Validation Rules

### Tier Configuration
- Tier level: 1-4 ✓
- Fee percentage: 0-100 ✓
- Interest multiplier: 100-500 ✓

### Authorization
- Only pool creator can configure tiers ✓
- Only pool creator can apply fees ✓
- Anyone can query tier info ✓
- Anyone can update participant tier ✓

### Calculations
- Fee = (deposit × fee-percentage) ÷ 100
- Tier determined by highest min-deposit threshold met

---

## Data Storage

### tier-configurations Map
```
Key: {pool-id: uint, tier-level: uint}
Value: {
  min-deposit: uint,
  fee-percentage: uint,
  interest-multiplier: uint
}
```

### participant-tiers Map
```
Key: {pool-id: uint, participant: principal}
Value: uint (tier-level)
```

---

## Integration Points

### Existing Functions Used
- `get-pool-info`: Validate pool exists
- `get-participant-deposit`: Get deposit amount
- `map-set` on `participant-deposits`: Deduct fees
- `map-set` on `pools`: Update interest balance

### No Changes To
- Pool creation
- Deposit joining
- Interest claiming
- Withdrawal process
- Auto-compounding

---

## Key Features

✨ **Automatic Tier Assignment**: Based on deposit amount
💰 **Flexible Fee Structure**: 0-100% per tier
🎯 **Interest Multipliers**: 100-500 basis points
🔄 **Creator Control**: Full customization per pool
📊 **Query Rich**: Comprehensive read-only functions

---

## Deployment Status

✅ Compiles without errors
✅ All variables defined
✅ Error handling complete
✅ Authorization enforced
✅ Data integrity maintained
✅ Backward compatible
✅ Ready for production

---

## Support

For detailed information, see:
- `FEATURE_IMPLEMENTATION.md` - Full feature details
- `TIER_SYSTEM_CODE_REFERENCE.md` - Complete code
- `IMPLEMENTATION_SUMMARY.md` - Step-by-step guide
- `VERIFICATION_REPORT.md` - Quality assurance

