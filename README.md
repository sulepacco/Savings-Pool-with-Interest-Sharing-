# 💰 Savings Pool with Interest Sharing

A decentralized savings pool smart contract on Stacks blockchain that allows users to pool their STX together and earn interest collectively! 🚀

## 🎯 What it does

This smart contract enables multiple users to:
- 🏦 Create savings pools with customizable terms
- 💎 Deposit STX into shared pools
- 📈 Earn interest distributed proportionally to contributions
- 🔒 Lock funds for specified periods to maximize returns
- 💸 Withdraw deposits and earned interest

## 🏗️ Core Features

### Pool Management
- **Create Pool**: Set minimum deposit and lock period
- **Join Pool**: Contribute STX to existing pools
- **Pool Statistics**: Track total balance, participants, and performance

### Interest Distribution
- **Proportional Rewards**: Interest shared based on contribution percentage
- **Compound Interest**: Reinvest earned interest to grow deposits
- **Yield Distribution**: Pool creators can add external interest

### Flexible Withdrawals
- **Scheduled Withdrawal**: Full access after lock period
- **Emergency Withdrawal**: Early exit with 10% penalty (goes to pool interest)
- **Interest Claims**: Claim earned interest every 144 blocks (~24 hours)

## 🚀 Quick Start

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet with STX

### Installation
```bash
git clone <your-repo>
cd savings-pool-with-interest-sharing
clarinet check
```

### Deploy Contract
```bash
clarinet deploy
```

## 📋 Usage Examples

### 1. Create a New Savings Pool
```clarity
(contract-call? .savings-pool-with-interest-sharing create-pool u5000000 u1440)
```
- Minimum deposit: 5 STX
- Lock period: 1440 blocks (~10 days)

### 2. Join an Existing Pool
```clarity
(contract-call? .savings-pool-with-interest-sharing join-pool u1 u10000000)
```
- Pool ID: 1
- Deposit: 10 STX

### 3. Add Interest to Pool
```clarity
(contract-call? .savings-pool-with-interest-sharing add-interest u1 u2000000)
```
- Adds 2 STX interest to pool 1

### 4. Claim Your Interest
```clarity
(contract-call? .savings-pool-with-interest-sharing claim-interest u1)
```

### 5. Withdraw Your Deposit
```clarity
(contract-call? .savings-pool-with-interest-sharing withdraw-deposit u1)
```

### 6. Check Pool Information
```clarity
(contract-call? .savings-pool-with-interest-sharing get-pool-info u1)
```

## 📊 Read-Only Functions

### Pool Information
- `get-pool-info`: Get complete pool details
- `get-pool-statistics`: Get calculated pool metrics
- `get-pool-apy`: Calculate annualized percentage yield

### Participant Data
- `get-participant-deposit`: Check your deposit details
- `get-participant-total-value`: See deposit + earned interest
- `get-time-until-unlock`: Blocks remaining until withdrawal

### Interest Calculations
- `calculate-interest-share`: Preview your interest earnings
- `get-contract-balance`: Total STX held by contract

## 🔒 Security Features

- **Access Control**: Only pool creators can manage their pools
- **Lock Periods**: Prevents premature withdrawals
- **Emergency Exits**: 10% penalty for early withdrawal
- **Minimum Deposits**: Configurable minimum amounts

## ⚙️ Configuration

### Default Settings
- **Minimum Deposit**: 1 STX (1,000,000 microSTX)
- **Interest Rate**: 5% basis points for yield distribution
- **Lock Period**: 1,440 blocks (~10 days)
- **Claim Cooldown**: 144 blocks (~24 hours)

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

## 📈 Economics Model

### Interest Distribution
Interest is distributed proportionally based on each participant's contribution to the total pool balance:

```
Your Interest Share = (Your Deposit / Total Pool Balance) × Total Interest
```

### APY Calculation
The contract calculates APY based on:
- Total interest earned over time
- Pool balance
- Time elapsed since pool creation

### Penalty Structure
- **Emergency Withdrawal**: 10% penalty added to pool interest
- **Early Claims**: Must wait 144 blocks between interest claims

## 🎮 Example Scenarios

### Scenario 1: Simple Pool Participation
1. Alice creates pool with 5 STX minimum, 7-day lock 🕒
2. Bob deposits 10 STX, Charlie deposits 20 STX 💰
3. Pool creator adds 1.5 STX interest 📈
4. Bob earns: (10/30) × 1.5 = 0.5 STX interest 🎉
5. Charlie earns: (20/30) × 1.5 = 1.0 STX interest 🎉

### Scenario 2: Compound Growth
1. Participants claim interest and compound it back 🔄
2. Larger balances earn more interest in subsequent rounds 📊
3. Pool grows exponentially over time 🚀

## 🛠️ Development

### Project Structure
```
├── contracts/
│   └── savings-pool-with-interest-sharing.clar
├── tests/
├── settings/
└── Clarinet.toml
```

### Building
```bash
clarinet build
```

## 📄 License

MIT License - feel free to fork and improve! 🎈

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

---

*Built with 💜 on Stacks blockchain*
