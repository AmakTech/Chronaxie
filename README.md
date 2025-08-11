# Chronaxie - Solstice Staking Protocol

**Automated property rental income distribution with cyclical rewards for fractional real estate shares**

Chronaxie is a sophisticated time-based staking protocol built as a subsidiary to the FractionFlow AMM on the Stacks blockchain. Named after the minimum time required for electrical stimulation in physiology, Chronaxie applies precise timing mechanisms to create a fair and sustainable property rental income distribution system.

## Overview

Chronaxie transforms fractional real estate investment by enabling property token holders to stake their assets and earn cyclical rental income rewards. The protocol leverages astronomical timing patterns (solstices and equinoxes) combined with chronaxie threshold mechanisms to create predictable, long-term value for participants.

## Core Concepts

### Chronaxie Threshold
The protocol implements a minimum activation time of 144 blocks (approximately 24 hours) before stakers become eligible for rewards. This "chronaxie threshold" prevents gaming and ensures committed participation.

### Solstice Cycles
Rewards follow natural astronomical cycles:
- **Annual Cycles**: 52,560 blocks (~1 year) create the primary rhythm
- **Solstice Periods**: Enhanced rewards during winter and summer solstices
- **Equinox Bonuses**: Additional incentives during spring and autumn equinoxes
- **Lunar Months**: 4,380 block distribution cycles for regular income

### Time-Based Multipliers
Longer staking periods unlock exponential reward multipliers:
- **Linear Growth**: First 10 chronaxie cycles (10x multiplier growth)
- **Moderate Growth**: Cycles 10-50 (slower multiplier increase)  
- **Sustained Growth**: Beyond 50 cycles (minimal but continued growth)
- **Maximum Multiplier**: 30x for the most committed long-term stakers

## Key Features

### Property Pool Management
- Create staking pools for individual properties
- Set annual rental yields and property valuations
- Activate solstice bonuses based on timing
- Distribute real rental income to reward pools

### Intelligent Staking
- Stake fractional property tokens for any duration
- Automatic chronaxie cycle tracking
- Compound reward calculations
- Seamless unstaking with reward auto-claiming

### Rental Income Distribution
- Property owners deposit actual rental income
- Rewards distributed proportionally to stakers
- Bonus multipliers for solstice participation
- Historical income tracking and analytics

### Advanced Reward System
- **Base Rewards**: Annual rental yield from property income
- **Solstice Bonus**: 5% extra during special astronomical periods
- **Chronaxie Bonus**: Time-based multipliers for commitment
- **Compound Growth**: Longer stakes earn increasingly higher returns

## Protocol Mechanics

### Staking Process
1. Property owners create staking pools with rental yield parameters
2. Token holders stake their fractional property shares
3. Chronaxie timer begins tracking commitment duration
4. Rewards accumulate based on property income and time multipliers

### Reward Calculation
```
Total Reward = Base Reward + Solstice Bonus + Chronaxie Bonus

Base Reward = (Staked Amount × Annual Yield × Duration) / Annual Blocks
Solstice Bonus = Base Reward × 5% (during solstice periods)
Chronaxie Bonus = Base Reward × Time Multiplier
```

### Distribution Cycles
- **Chronaxie Eligibility**: Minimum 144 blocks staked
- **Lunar Distributions**: Monthly reward calculations
- **Solstice Events**: Quarterly bonus activations
- **Annual Resets**: Yearly cycle completions

## Smart Contract Architecture

### Core Data Structures
- **Property Pools**: Track staking metrics and reward pools per property
- **Staker Positions**: Individual stake amounts, timing, and reward history
- **Solstice Periods**: Astronomical cycle tracking and bonus rates
- **Rental Income**: Historical distribution records and analytics

### Time Management
- **Block-based timing**: All durations measured in Stacks blocks
- **Astronomical alignment**: Solstice and equinox period detection
- **Chronaxie cycles**: Precise threshold enforcement
- **Emergency controls**: Protocol pause capabilities for security

### Integration Points
- **FractionFlow AMM**: Seamless token compatibility
- **Property Registry**: Real estate asset verification
- **Income Oracles**: Rental payment data feeds
- **Governance**: Community-driven parameter updates

## Economic Model

### Sustainable Yields
- Real rental income provides base rewards
- Property appreciation creates additional value
- Time commitment bonuses incentivize stability
- Astronomical cycles prevent manipulation

### Incentive Alignment
- Property owners benefit from increased token utility
- Long-term stakers earn maximum multipliers
- Short-term participants receive fair base rewards
- Protocol fees support ongoing development

### Risk Management
- Minimum staking durations prevent flash attacks
- Chronaxie thresholds ensure genuine commitment
- Emergency pause mechanisms protect user funds
- Graduated reward structures encourage participation

## Usage Examples

### Property Owner
```clarity
;; Create a staking pool for property #123
(contract-call? .chronaxie create-property-pool 
  u123 u800 u1000000 u1500) ;; 8% yield, $1M value, 15x multiplier

;; Distribute monthly rental income
(contract-call? .chronaxie distribute-rental-income 
  u123 u6667) ;; $6,667 monthly income
```

### Token Holder
```clarity
;; Stake 1000 property tokens
(contract-call? .chronaxie stake-property-tokens u123 u1000)

;; Check chronaxie status
(contract-call? .chronaxie get-chronaxie-status tx-sender u123)

;; Claim accumulated rewards
(contract-call? .chronaxie claim-rewards u123)

;; Unstake tokens after commitment period
(contract-call? .chronaxie unstake-property-tokens u123 u500)
```

### Analytics
```clarity
;; View protocol statistics
(contract-call? .chronaxie get-protocol-stats)

;; Check solstice timing
(contract-call? .chronaxie get-solstice-info)

;; Estimate future rewards
(contract-call? .chronaxie estimate-rewards u123 tx-sender u5040) ;; 5040 blocks ahead
```

## Security Features

### Time-Lock Mechanisms
- Minimum staking duration enforcement
- Chronaxie threshold validation
- Gradual reward unlocking
- Anti-manipulation timing

### Access Controls
- Owner-only administrative functions
- Property-specific permissions
- Emergency pause capabilities
- Upgrade path restrictions

### Economic Security
- Over-collateralization requirements
- Reward pool validation
- Distribution limits
- Slashing prevention


## Technical Specifications

### Blockchain: Stacks
### Language: Clarity Smart Contracts
### Block Time: ~10 minutes average
### Precision: 1,000,000 (6 decimal places)
### Max Multiplier: 30x (3000 basis points)
### Min Stake Duration: 1008 blocks (~1 week)

## Contract Constants

```clarity
CHRONAXIE_THRESHOLD: 144 blocks (~24 hours)
SOLSTICE_CYCLE: 52,560 blocks (~1 year)
EQUINOX_PERIOD: 26,280 blocks (~6 months)
LUNAR_MONTH: 4,380 blocks (~1 month)
BASE_ANNUAL_YIELD: 800 (8%)
SOLSTICE_BONUS: 500 (5%)
EQUINOX_BONUS: 300 (3%)
```


