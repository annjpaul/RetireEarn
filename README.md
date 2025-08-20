# RetireEarn

A DeFi lending protocol optimized for retirement savings with long-term lending strategies on the Stacks blockchain.

## Description

RetireEarn is a smart contract that combines retirement planning with decentralized finance. Users can deposit STX tokens for retirement savings with enhanced rewards for longer commitment periods. The platform also enables peer-to-peer lending where retirement account holders can lend to borrowers and earn additional interest based on their lock-up duration.

## Features

- **Retirement Savings**: Deposit STX with flexible lock-up periods (1, 5, or 10 years)
- **Tiered Interest Rates**: Higher returns for longer commitment periods
- **Peer-to-Peer Lending**: Retirement savers can fund loan requests from borrowers
- **Collateralized Loans**: All loans require 150% collateralization for security
- **Early Withdrawal Option**: Withdraw funds early with a 10% penalty
- **Protocol Fees**: Sustainable 0.5% fee structure
- **Interest Earnings**: Claim earnings from funded loans after repayment

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 2.5
- **Minimum Deposit**: 1 STX (1,000,000 microSTX)
- **Lock Periods**: 
  - Short-term: ~1 year (52,560 blocks)
  - Medium-term: ~5 years (262,800 blocks)
  - Long-term: ~10 years (525,600 blocks)

### Interest Rate Structure

| Lock Duration | Base Rate | Bonus Rate | Total Rate |
|---------------|-----------|------------|------------|
| 1 Year        | 5%        | +2%        | 7%         |
| 5 Years       | 5%        | +4%        | 9%         |
| 10 Years      | 5%        | +8%        | 13%        |

### Loan Interest Rates

- Short-term loans: 4%
- Medium-term loans: 6%
- Long-term loans: 8%

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks development environment
- [Node.js](https://nodejs.org/) - For running tests
- [Stacks CLI](https://docs.stacks.co/docs/cli) - For deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd RetireEarn
```

2. Navigate to the contract directory:
```bash
cd RetireEarn_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Deposit for Retirement Savings

```clarity
;; Deposit 10 STX for 5-year retirement plan
(contract-call? .RetireEarn deposit u10000000 u262800)
```

### Request a Loan

```clarity
;; Request 5 STX loan for 1 year with 7.5 STX collateral
(contract-call? .RetireEarn request-loan u5000000 u52560 u7500000)
```

### Fund a Loan Request

```clarity
;; Fund loan ID 1 with 3 STX from retirement account
(contract-call? .RetireEarn fund-loan u1 u3000000)
```

### Repay a Loan

```clarity
;; Repay loan ID 1 (borrower only)
(contract-call? .RetireEarn repay-loan u1)
```

### Claim Loan Earnings

```clarity
;; Claim earnings from funded loan ID 1
(contract-call? .RetireEarn claim-loan-earnings u1)
```

### Early Withdrawal

```clarity
;; Withdraw 2 STX early (10% penalty applied)
(contract-call? .RetireEarn withdraw u2000000)
```

## Contract Functions Documentation

### Public Functions

#### `deposit(amount, lock-duration)`
Deposit STX for retirement savings with specified lock duration.
- `amount`: Amount in microSTX (minimum 1,000,000)
- `lock-duration`: Lock period in blocks (52560, 262800, or 525600)
- Returns: `(ok amount)` on success

#### `request-loan(amount, duration-blocks, collateral)`
Create a loan request that retirement savers can fund.
- `amount`: Loan amount in microSTX
- `duration-blocks`: Loan duration in blocks
- `collateral`: Collateral amount (minimum 150% of loan amount)
- Returns: `(ok loan-id)` on success

#### `fund-loan(loan-id, amount)`
Fund a loan request using retirement account balance.
- `loan-id`: ID of the loan to fund
- `amount`: Amount to lend in microSTX
- Returns: `(ok true)` on success

#### `repay-loan(loan-id)`
Repay a loan with interest (borrower only).
- `loan-id`: ID of the loan to repay
- Returns: `(ok repayment-amount)` on success

#### `claim-loan-earnings(loan-id)`
Claim interest earned from funded loans.
- `loan-id`: ID of the repaid loan
- Returns: `(ok earnings)` on success

#### `withdraw(amount)`
Withdraw from retirement account with early penalty if applicable.
- `amount`: Amount to withdraw in microSTX
- Returns: `(ok withdrawal-amount)` on success

### Read-Only Functions

#### `get-user-account(user)`
Get user's retirement account information.

#### `get-loan(loan-id)`
Get loan details by ID.

#### `calculate-retirement-interest-rate(lock-duration)`
Calculate interest rate based on lock duration.

#### `calculate-loan-interest-rate(duration-blocks)`
Calculate loan interest rate based on duration.

#### `calculate-repayment-amount(loan-id)`
Calculate total repayment amount for a loan.

#### `calculate-lender-earnings(loan-id, lender)`
Calculate earnings for a lender on a specific loan.

#### `get-contract-stats()`
Get overall contract statistics.

## Deployment Guide

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Environment Configuration

Update the respective `.toml` files in the `settings/` directory with your deployment parameters:

- **Testnet**: For testing and development
- **Mainnet**: For production deployment
- **Devnet**: For local development

## Security Notes

### Risk Considerations

1. **Early Withdrawal Penalty**: 10% penalty applies for withdrawals before lock period ends
2. **Loan Collateralization**: All loans require 150% over-collateralization
3. **Smart Contract Risk**: Standard smart contract risks apply
4. **Interest Rate Risk**: Rates are fixed at contract level
5. **Liquidity Risk**: Funds locked during commitment periods

### Best Practices

- **Start Small**: Begin with smaller amounts to understand the platform
- **Understand Lock Periods**: Choose appropriate lock durations for your goals
- **Monitor Loan Performance**: Track funded loans and claim earnings promptly
- **Collateral Management**: Ensure adequate collateral for loan requests
- **Regular Audits**: Contract should be audited before mainnet deployment

### Emergency Functions

The contract owner can adjust the protocol fee rate using:
```clarity
(contract-call? .RetireEarn set-protocol-fee new-fee)
```

### Security Audit Status

⚠️ **Important**: This contract has not been formally audited. Users should exercise caution and consider getting a professional security audit before deploying to mainnet.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests for new features
4. Ensure all tests pass: `npm test`
5. Submit a pull request

## License

This project is open source. Please refer to the LICENSE file for details.

## Support

For issues, questions, or contributions, please open an issue in the repository or contact the development team.

---

**Disclaimer**: This software is provided as-is without warranty. Users should understand the risks involved in DeFi protocols and only invest what they can afford to lose. The long-term nature of retirement savings makes this protocol particularly important to understand fully before use.