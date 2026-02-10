# Git Commit Information

## Commit Message (One-liner)

```
Introduce tiered membership system with dynamic fee structures and interest multipliers
```

## Pull Request Title

```
Introduce Tiered Membership Levels with Dynamic Fee Structures
```

## Pull Request Description

### Overview
This PR introduces a sophisticated tiering system that transforms pool economics by enabling creators to define membership tiers with customizable deposit requirements, fee structures, and interest multipliers. Participants automatically qualify for tiers based on their contribution levels, creating a scalable incentive mechanism.

### What's New

**Tiered Membership Framework**
- Support for up to 4 membership tiers per pool (Bronze, Silver, Gold, Platinum)
- Configurable minimum deposit thresholds for each tier
- Dynamic fee percentages (0-100%) per tier
- Interest multiplier settings (100-500 basis points) for tier-based rewards

**Core Capabilities**
- `configure-tier`: Pool creators define tier parameters
- `update-participant-tier`: Automatic tier assignment based on deposit amount
- `apply-tier-fee`: Collect tier-based fees and route to interest pool
- `get-tier-configuration`: Query tier settings
- `calculate-tier-from-deposit`: Determine tier eligibility
- `get-tier-fee` & `get-tier-interest-multiplier`: Retrieve tier benefits

### Key Features

✨ **Capital Incentivization** - Larger deposits unlock better tier benefits
💰 **Revenue Generation** - Pool creators monetize through tiered fee structures
🎯 **Flexible Configuration** - Each pool defines independent tier economics
🔄 **Automatic Assignment** - Participants automatically qualify for tiers
📊 **Query-Rich API** - Comprehensive read-only functions for tier analytics

### Technical Details

**New Data Structures**
- `tier-configurations`: Stores tier settings (min-deposit, fee-percentage, interest-multiplier)
- `participant-tiers`: Tracks participant tier assignments

**New Error Codes**
- `ERR_TIER_NOT_FOUND (u111)`: Tier configuration not found
- `ERR_INVALID_TIER_CONFIG (u112)`: Invalid tier parameters

**Validation Rules**
- Tier levels: 1-4
- Fee percentage: 0-100
- Interest multiplier: 100-500 basis points

### Testing
✅ Contract compiles successfully with `clarinet check`
✅ All variables properly defined before use
✅ Self-contained feature with no breaking changes
✅ No external dependencies

### Usage Pattern

```clarity
Pool Creator Setup:
1. configure-tier pool-id=1 tier-level=1 min-deposit=1000000 fee-percentage=2 interest-multiplier=100
2. configure-tier pool-id=1 tier-level=2 min-deposit=5000000 fee-percentage=1 interest-multiplier=150

Participant Lifecycle:
1. join-pool pool-id=1 amount=6000000
2. update-participant-tier pool-id=1 participant=<address>
3. apply-tier-fee pool-id=1 participant=<address>
```

### Benefits

- **For Creators**: New monetization channel through tiered fee structures
- **For Participants**: Clear incentives for larger contributions
- **For Ecosystem**: Enhanced pool economics and capital efficiency
- **For Developers**: Clean, extensible API for tier-based features

### Breaking Changes
None - feature is fully backward compatible

### Files Modified
- `contracts/savings-pool-with-interest-sharing.clar`: Added tier system implementation

