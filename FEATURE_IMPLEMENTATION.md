# Tiered Membership Levels with Dynamic Fee Structure

## Feature Overview

This feature introduces a sophisticated tiering system that allows pool creators to define membership tiers (Bronze, Silver, Gold, Platinum) with customizable deposit requirements, fee structures, and interest multipliers. Participants automatically qualify for tiers based on their deposit amounts, creating incentives for larger contributions while enabling creators to monetize their pools through tiered fees.

## Value Proposition

- **Capital Incentivization**: Encourages larger deposits through tiered benefits
- **Revenue Generation**: Pool creators can collect fees from participants based on tier levels
- **Flexible Customization**: Each pool can define its own tier structure independently
- **Scalable Design**: Supports up to 4 tiers per pool with configurable parameters
- **Developer Experience**: Simple, self-contained API for tier management

## Implementation Details

### New Data Structures

#### tier-configurations Map
Stores tier settings per pool:
- `pool-id`: Unique pool identifier
- `tier-level`: Tier number (1-4)
- `min-deposit`: Minimum deposit required for this tier
- `fee-percentage`: Fee percentage (0-100) charged to participants
- `interest-multiplier`: Interest multiplier (100-500 basis points)

#### participant-tiers Map
Tracks each participant's current tier:
- `pool-id`: Unique pool identifier
- `participant`: Principal address
- `tier-level`: Current tier (0 if no tier assigned)

### New Error Constants

- `ERR_TIER_NOT_FOUND (u111)`: Tier configuration not found
- `ERR_INVALID_TIER_CONFIG (u112)`: Invalid tier configuration parameters

### Public Functions

#### configure-tier
Sets up tier configuration for a pool. Only pool creator can call.

Parameters:
- `pool-id`: Target pool
- `tier-level`: Tier to configure (1-4)
- `min-deposit`: Minimum deposit for this tier
- `fee-percentage`: Fee percentage (0-100)
- `interest-multiplier`: Interest multiplier (100-500)

Returns: `(ok true)` on success

#### update-participant-tier
Automatically assigns participant to appropriate tier based on deposit amount.

Parameters:
- `pool-id`: Target pool
- `participant`: Participant principal

Returns: `(ok tier-level)` with assigned tier

#### apply-tier-fee
Deducts tier fee from participant's deposit and adds to pool interest balance.

Parameters:
- `pool-id`: Target pool
- `participant`: Participant principal

Returns: `(ok fee-amount)` with deducted fee

### Read-Only Functions

#### get-tier-configuration
Retrieves tier settings for a specific tier level.

#### get-participant-tier
Gets current tier assignment for a participant.

#### calculate-tier-from-deposit
Determines appropriate tier based on deposit amount.

#### get-tier-fee
Retrieves fee percentage for a tier.

#### get-tier-interest-multiplier
Retrieves interest multiplier for a tier.

## Usage Example

1. Pool creator calls `configure-tier` to set up 4 tiers:
   - Tier 1: min 1M STX, 2% fee, 100x multiplier
   - Tier 2: min 5M STX, 1% fee, 150x multiplier
   - Tier 3: min 10M STX, 0.5% fee, 200x multiplier
   - Tier 4: min 25M STX, 0% fee, 250x multiplier

2. Participant joins pool with 6M STX deposit

3. Creator calls `update-participant-tier` to assign Tier 2

4. Creator calls `apply-tier-fee` to collect 1% fee (60k STX)

5. Participant's deposit becomes 5.94M STX, fee goes to interest pool

## Compilation Status

✅ Contract compiles successfully with `clarinet check`
✅ No critical errors
✅ All variables properly defined before use
✅ Self-contained feature with no external dependencies

