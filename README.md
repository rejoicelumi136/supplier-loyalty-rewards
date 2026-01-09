A blockchain-based loyalty program that rewards SME businesses with tokens for maintaining on-time delivery performance with their suppliers. This system creates transparency and accountability in the supply chain while incentivizing reliable delivery schedules.

## Overview

The Supplier Loyalty Rewards system allows businesses to earn reward tokens based on their delivery performance. Suppliers can register, track deliveries, and accumulate loyalty points that translate into tangible rewards. The smart contract manages delivery records, calculates performance metrics, and distributes tokens fairly based on on-time delivery rates.

## Key Features

- **Supplier Registration**: Businesses can register as suppliers with their details
- **Delivery Tracking**: Record and verify delivery completion status
- **Performance Scoring**: Automatic calculation of on-time delivery rates
- **Token Rewards**: Earn loyalty tokens based on delivery performance
- **Milestone Tiers**: Different reward levels based on performance thresholds
- **Redemption System**: Convert earned tokens into benefits or rewards
- **Admin Controls**: Contract owner can manage parameters and emergency situations

## How It Works

1. **Registration**: Suppliers register with their business information
2. **Delivery Logging**: Each delivery is recorded with expected and actual delivery times
3. **Performance Tracking**: System automatically calculates on-time delivery percentage
4. **Token Distribution**: Rewards are distributed based on performance tiers:
   - Bronze Tier: 60-74% on-time rate
   - Silver Tier: 75-89% on-time rate
   - Gold Tier: 90-94% on-time rate
   - Platinum Tier: 95%+ on-time rate
5. **Rewards Redemption**: Suppliers can redeem accumulated tokens for benefits

## Technical Details

- Written in Clarity for Stacks blockchain
- No external dependencies or cross-contract calls
- Simple, transparent logic for performance calculation
- Secure token management and distribution

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet check
clarinet test
```

### Usage

The contract provides functions for:
- Registering suppliers
- Logging delivery records
- Claiming performance rewards
- Redeeming tokens
- Querying performance metrics

## Contract Functions

### Public Functions
- `register-supplier`: Register a new supplier
- `log-delivery`: Record a delivery attempt
- `claim-rewards`: Claim earned tokens based on performance
- `redeem-tokens`: Redeem tokens for benefits
- `update-supplier-info`: Update supplier details

### Read-Only Functions
- `get-supplier-info`: Retrieve supplier details
- `get-delivery-record`: Get specific delivery information
- `calculate-performance-rate`: Calculate on-time delivery percentage
- `get-reward-tier`: Determine current reward tier
- `get-token-balance`: Check available token balance

## License

MIT License
