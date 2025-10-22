# Franchise Royalty Automator

A Clarity smart contract for the Stacks blockchain that automates franchise royalty fee collection and distribution. This contract enables franchisors to manage multiple franchisees with customizable royalty rates and automatic payment processing.

## Overview

The Franchise Royalty Automator streamlines the franchise fee collection process by:
- Automatically calculating and transferring royalty fees based on revenue deposits
- Supporting multiple franchisees with individual royalty rates
- Maintaining transparent accounting records for all parties
- Eliminating manual payment processing and reducing errors

## Features

### Core Functionality
- **Automated Royalty Calculation**: Uses basis points (1% = 100 basis points) for precise percentage calculations
- **Instant Payment Processing**: Royalties are automatically transferred to the franchisor upon revenue deposit
- **Multi-Franchisee Support**: Manage unlimited franchisees with individual royalty rates
- **Transparent Accounting**: Track total revenue and royalties paid per franchisee
- **Flexible Rate Management**: Update royalty rates for existing franchisees as needed

### Security Features
- Owner-controlled franchisor assignment
- Franchisor-only access to franchisee registration and rate updates
- Protection against duplicate registrations
- Input validation for all operations

## Contract Architecture

### Constants
- `CONTRACT_OWNER`: The deployer of the contract
- `BASIS_POINTS`: 10,000 (for percentage calculations)
- Error codes for various failure scenarios

### Data Storage
- `franchisor-principal`: The master franchisor's principal address
- `franchisee-royalty-rates`: Maps franchisee principals to their royalty rates
- `total-royalties-paid`: Tracks cumulative royalties per franchisee
- `total-revenue-deposited`: Tracks cumulative revenue per franchisee

## Usage Guide

### Initial Setup

#### 1. Set the Franchisor
The contract owner must first designate the franchisor principal:

```clarity
(contract-call? .franchise-royalty-automator set-franchisor 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### 2. Register Franchisees
The franchisor registers each franchisee with their royalty rate:

```clarity
;; Register a franchisee with a 5% royalty rate (500 basis points)
(contract-call? .franchise-royalty-automator 
  register-franchisee 
  'SP3FGQ8Z7JY4BWKGXCH8Y8VH2HCJVJ2QV8WVH9T3X
  u500)
```

### Regular Operations

#### Deposit Revenue and Pay Royalty
Franchisees deposit their revenue, and royalties are automatically calculated and transferred:

```clarity
;; Deposit 1000 STX (1,000,000,000 microSTX)
;; With a 5% rate, 50 STX goes to franchisor, 950 STX stays with franchisee
(contract-call? .franchise-royalty-automator 
  deposit-revenue-and-pay-royalty 
  u1000000000)
```

#### Update Franchisee Rate
The franchisor can update a franchisee's royalty rate:

```clarity
;; Update to 7.5% (750 basis points)
(contract-call? .franchise-royalty-automator 
  update-franchisee-rate 
  'SP3FGQ8Z7JY4BWKGXCH8Y8VH2HCJVJ2QV8WVH9T3X
  u750)
```

### Query Functions

#### Get Franchisee Rate
```clarity
(contract-call? .franchise-royalty-automator 
  get-franchisee-rate 
  'SP3FGQ8Z7JY4BWKGXCH8Y8VH2HCJVJ2QV8WVH9T3X)
```

#### Get Total Royalty Paid
```clarity
(contract-call? .franchise-royalty-automator 
  get-total-royalty-paid 
  'SP3FGQ8Z7JY4BWKGXCH8Y8VH2HCJVJ2QV8WVH9T3X)
```

#### Get Total Revenue Deposited
```clarity
(contract-call? .franchise-royalty-automator 
  get-total-revenue-deposited 
  'SP3FGQ8Z7JY4BWKGXCH8Y8VH2HCJVJ2QV8WVH9T3X)
```

#### Calculate Royalty for Amount
```clarity
;; Calculate royalty for a potential deposit
(contract-call? .franchise-royalty-automator 
  calculate-royalty-for-amount 
  'SP3FGQ8Z7JY4BWKGXCH8Y8VH2HCJVJ2QV8WVH9T3X
  u1000000000)
```

#### Get Franchisor
```clarity
(contract-call? .franchise-royalty-automator get-franchisor)
```

## Royalty Rate Examples

| Percentage | Basis Points | Example (1000 STX deposit) |
|------------|--------------|----------------------------|
| 1%         | 100          | 10 STX to franchisor      |
| 2.5%       | 250          | 25 STX to franchisor      |
| 5%         | 500          | 50 STX to franchisor      |
| 7.5%       | 750          | 75 STX to franchisor      |
| 10%        | 1000         | 100 STX to franchisor     |
| 15%        | 1500         | 150 STX to franchisor     |

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller lacks required permissions |
| u101 | ERR_FRANCHISEE_NOT_REGISTERED | Franchisee not found in system |
| u102 | ERR_INVALID_ROYALTY_RATE | Rate exceeds 100% (10,000 basis points) |
| u103 | ERR_ZERO_DEPOSIT_AMOUNT | Deposit amount must be greater than zero |
| u104 | ERR_ALREADY_REGISTERED | Franchisee already registered |
| u105 | ERR_PAYMENT_FAILED | STX transfer failed |

## Events

The contract emits events for successful royalty payments:

```clarity
{
  action: "royalty-payment",
  franchisee: <principal>,
  total-deposited: <uint>,
  royalty-paid: <uint>,
  franchisee-kept: <uint>
}
```

## Security Considerations

1. **Access Control**: Only the contract owner can set the franchisor, and only the franchisor can register/update franchisees
2. **Input Validation**: All inputs are validated before processing
3. **Rate Limits**: Royalty rates cannot exceed 100% (10,000 basis points)
4. **Atomic Operations**: Payment and accounting updates occur atomically
5. **No Reentrancy**: The contract design prevents reentrancy attacks

## Development

### Requirements
- Clarinet 0.31.1 or compatible version
- Stacks blockchain testnet/mainnet access

### Testing
Run Clarinet checks to verify contract validity:

```bash
clarinet check
```

### Deployment
1. Deploy the contract to your chosen network
2. Set the franchisor principal
3. Register franchisees with their respective rates
4. Begin processing revenue deposits

## Use Cases

- **Traditional Franchises**: Fast food chains, retail stores, service businesses
- **Digital Franchises**: SaaS resellers, content licensing, platform partnerships
- **Licensing Agreements**: Brand licensing, IP royalties, trademark usage
- **Revenue Sharing**: Partner networks, affiliate programs, reseller agreements

## Limitations

- All transactions use STX (Stacks native token)
- Royalty rates apply to entire deposit amounts
- Once deployed, the contract owner cannot be changed
- Historical rates are not tracked (only current rate per franchisee)

## Future Enhancements

Potential improvements for future versions:
- Multi-token support (SIP-010 fungible tokens)
- Tiered royalty rates based on revenue volume
- Time-locked rate changes with notice periods
- Historical rate tracking and reporting
- Batch processing for multiple franchisees
- Emergency pause functionality

## License

This contract is provided as-is for educational and commercial use. Ensure proper auditing before production deployment.

## Support

For issues, questions, or contributions, please refer to the project repository or contact the development team.

---

**Version**: 1.0.0  
**Compatible with**: Clarinet 0.31.1+  
**Network**: Stacks Blockchain