# Strata Finance

> Bitcoin-Native Lending Protocol on Stacks - Institutional-Grade DeFi for Bitcoin

Strata Finance is a decentralized lending protocol built on the Stacks blockchain, enabling users to supply Bitcoin (via sBTC), earn yield, and borrow against their collateral with institutional-grade security and compliance features.

##  Features

### Core Functionality
- **Supply & Earn**: Deposit sBTC and earn interest from borrowers
- **Collateralized Lending**: Borrow against your Bitcoin collateral
- **Automated Liquidations**: Protocol-protected through health factor monitoring
- **Real-time Interest Accrual**: Dynamic interest rates based on utilization

### Institutional Features
- **Whitelist Compliance**: Optional KYC/AML address whitelisting
- **Configurable Parameters**: Adjustable collateral ratios and interest rates
- **Emergency Pause**: Circuit breaker for security incidents
- **Transparent Analytics**: On-chain protocol statistics and health metrics

##  Protocol Parameters

| Parameter | Default Value | Description |
|-----------|---------------|-------------|
| Collateral Ratio | 150% | Minimum collateral required to borrow |
| Liquidation Threshold | 125% | Health factor below which loans can be liquidated |
| Interest Rate | 5% APR | Annual interest rate for borrowers |
| Protocol Fee | 0.5% | Fee on interest payments |

##  Architecture

### Smart Contract Structure

```
strata-finance.clar
├── Constants & Error Codes
├── Protocol Parameters (configurable)
├── Data Storage
│   ├── suppliers (balances)
│   ├── borrowers (balances)
│   ├── loans (loan records)
│   └── whitelisted-addresses
├── Read-Only Functions
│   ├── get-supplier-balance
│   ├── get-loan
│   ├── calculate-health-factor
│   └── get-protocol-stats
├── Public Functions
│   ├── supply
│   ├── withdraw
│   ├── borrow
│   ├── repay
│   └── liquidate
└── Admin Functions
    ├── set-collateral-ratio
    ├── set-interest-rate
    ├── toggle-pause
    └── whitelist management
```

##  Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js 16+ (for testing)
- Stacks wallet for testnet/mainnet deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/divine1163/Strata-Finance.git
cd strata-finance

# Install Clarinet (if not already installed)
curl -L https://github.com/hirosystems/clarinet/releases/download/v1.8.0/clarinet-linux-x64.tar.gz | tar xz
sudo mv clarinet /usr/local/bin

# Check Clarinet installation
clarinet --version
```

### Development Setup

```bash
# Initialize Clarinet project (if starting fresh)
clarinet new strata-finance
cd strata-finance

# Add the contract
cp path/to/strata-finance.clar contracts/

# Check syntax
clarinet check

# Run tests
clarinet test

# Start local development console
clarinet console
```

##  Usage Examples

### Supply sBTC

```clarity
;; Supply 10 sBTC to earn yield
(contract-call? .strata-finance supply u10000000)
```

### Borrow Against Collateral

```clarity
;; Borrow 5 sBTC with 10 sBTC collateral (200% collateralization)
(contract-call? .strata-finance borrow u10000000 u5000000)
```

### Repay Loan

```clarity
;; Repay loan #1
(contract-call? .strata-finance repay u1 u5000000)
```

### Check Protocol Stats

```clarity
;; Get protocol statistics
(contract-call? .strata-finance get-protocol-stats)
```

### Check Loan Health

```clarity
;; Check health factor for loan #1
(contract-call? .strata-finance calculate-health-factor u1)
```

##  Security Considerations

### Auditing
- Smart contract is currently **UNAUDITED**
- Do not deploy to mainnet without professional security audit
- Recommended auditors: Trail of Bits, Quantstamp, OpenZeppelin

### Known Limitations
- This is a reference implementation for demonstration
- Production deployment requires:
  - Integration with actual sBTC token contract
  - Oracle integration for price feeds
  - Comprehensive test coverage
  - Multi-sig admin controls
  - Time-weighted interest calculations

### Best Practices
- Always check health factors before borrowing
- Monitor liquidation thresholds
- Use multi-sig for admin operations in production
- Implement emergency pause procedures

##  Roadmap

### Phase 1: Core Protocol 
- [ ] Basic lending and borrowing
- [ ] Collateral management
- [ ] Liquidation mechanism
- [ ] Admin controls

### Phase 2: Enhancement (Q1 2025)
- [ ] Oracle integration for real-time pricing
- [ ] Variable interest rate model
- [ ] Flash loan functionality
- [ ] Governance token

### Phase 3: Institutional Features (Q2 2025)
- [ ] Advanced compliance hooks
- [ ] Custodian integration
- [ ] Institutional reporting dashboard
- [ ] Multi-asset collateral support

### Phase 4: Cross-Chain (Q3 2025)
- [ ] Bridge to other Bitcoin L2s
- [ ] Cross-chain collateral
- [ ] Unified liquidity pools