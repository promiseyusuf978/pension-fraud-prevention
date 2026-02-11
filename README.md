
## Overview

This smart contract manages pension fund distributions for retirees, requiring verified biometric authentication before releasing funds. The system maintains a secure record of all beneficiaries, their fund allocations, and withdrawal history while preventing unauthorized access through multi-factor verification.

## Core Features

### Beneficiary Management
- Register new pension beneficiaries with initial fund allocations
- Update beneficiary information and fund amounts
- Track active and inactive accounts
- Maintain complete beneficiary profiles including age, retirement date, and biometric hash

### Biometric Verification System
- Store hashed biometric templates for each beneficiary
- Verify biometric data before fund disbursement
- Support biometric hash updates for security maintenance
- Prevent unauthorized withdrawals through biometric mismatch detection

### Fund Distribution
- Monthly pension disbursements based on beneficiary allocations
- Automated fund release upon successful biometric verification
- Configurable minimum and maximum withdrawal limits
- Track total funds distributed and remaining balances

### Anti-Fraud Mechanisms
- Multiple failed verification attempt tracking
- Account suspension after excessive failed attempts
- Cooldown periods between withdrawal requests
- Administrator override capabilities for legitimate issues
- Comprehensive audit trail of all transactions

### Administrative Controls
- Owner-only privileged functions for system management
- Emergency pause functionality for security incidents
- Fund pool management and replenishment
- System-wide parameter configuration

## Architecture

The contract implements a single-contract architecture with the following data structures:

- **Beneficiary Registry**: Maps principal addresses to beneficiary records
- **Verification Logs**: Tracks verification attempts and outcomes
- **Withdrawal History**: Records all successful pension distributions
- **System Configuration**: Stores operational parameters and limits

## Security Model

1. **Biometric Authentication**: Uses cryptographic hashes for secure biometric comparison
2. **Rate Limiting**: Enforces cooldown periods between transactions
3. **Attempt Monitoring**: Locks accounts after multiple failed verifications
4. **Owner Authorization**: Critical functions require contract owner privileges
5. **Immutable Records**: All transactions create permanent audit entries

## Usage

### For Administrators
1. Deploy contract and fund the pension pool
2. Register beneficiaries with biometric hashes
3. Configure system parameters (limits, cooldowns, thresholds)
4. Monitor verification attempts and withdrawal patterns

### For Beneficiaries
1. Request pension withdrawal with biometric data
2. System verifies biometric hash against stored record
3. Upon successful verification, funds are transferred
4. Withdrawal is recorded in transaction history

## Contract Functions

### Public Functions
- `register-beneficiary`: Add new retiree to the system
- `request-withdrawal`: Initiate pension payment with biometric verification
- `update-biometric`: Change stored biometric hash for security
- `check-balance`: View available pension funds
- `get-withdrawal-history`: Retrieve transaction records

### Administrative Functions
- `suspend-beneficiary`: Disable account for fraud investigation
- `reactivate-beneficiary`: Restore suspended account
- `add-funds-to-pool`: Replenish pension fund reserves
- `update-system-parameters`: Modify operational settings
- `emergency-pause`: Halt all withdrawals during security events

### Read-Only Functions
- `get-beneficiary-info`: Retrieve complete beneficiary record
- `get-total-pool-balance`: View available pension reserves
- `verify-eligibility`: Check if beneficiary can request withdrawal
- `get-failed-attempts`: View verification failure count

## Configuration Parameters

- Minimum withdrawal amount: Prevents micro-transaction spam
- Maximum withdrawal per period: Limits potential fraud exposure
- Verification cooldown: Time required between withdrawal attempts
- Max failed attempts: Threshold before account suspension
- Monthly allocation: Standard pension amount per beneficiary

## Development

Built with Clarinet for the Stacks blockchain.

### Testing
```bash
clarinet check
clarinet test
```

### Deployment
Configure network settings in `Clarinet.toml` and deploy to desired environment.

## License

MIT
