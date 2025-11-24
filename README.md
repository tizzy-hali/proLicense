# proLicense

A Clarity smart contract for the Stacks blockchain that creates verifiable, on-chain records of professional occupational licenses. This contract enables instant, trustless validation of certified professional status without relying on centralized databases or intermediaries.

## Overview

proLicense provides a decentralized solution for professional license verification by storing immutable license records on the Stacks blockchain. The contract maintains a registry of professional licenses with complete metadata, verification hashes, and status tracking, allowing anyone to instantly verify the validity of a professional's credentials.

## Features

- **On-Chain License Registry**: Permanent, tamper-proof storage of professional license information
- **Multi-Index Lookup**: Query licenses by ID, license number, or holder address
- **Authorization System**: Role-based access control for authorized license issuers
- **License Lifecycle Management**: Support for activation, renewal, suspension, and revocation
- **Expiration Tracking**: Automated validation checks based on expiry dates
- **Verification Hash**: Cryptographic proof linking on-chain records to off-chain documents
- **Holder Management**: Track multiple licenses per professional
- **Instant Verification**: Public read-only functions for real-time credential validation

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest
- **Contract Owner**: Deployer address
- **Maximum Licenses per Holder**: 50

### Data Structures

#### License Record
```clarity
{
  holder: principal,
  profession: (string-ascii 100),
  license-number: (string-ascii 50),
  issuing-authority: (string-ascii 100),
  issue-date: uint,
  expiry-date: uint,
  status: (string-ascii 20),
  verification-hash: (buff 32)
}
```

#### License Status Values
- `active`: License is currently valid
- `suspended`: Temporarily inactive
- `revoked`: Permanently invalidated
- `expired`: Past expiry date

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Caller is not authorized |
| u101 | err-not-found | License does not exist |
| u102 | err-already-exists | License number already registered |
| u103 | err-invalid-license | License data is invalid |
| u104 | err-license-expired | License has expired |
| u105 | err-license-revoked | License has been revoked |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd proLicense
```

2. Navigate to the contract directory:
```bash
cd proLicense_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
clarinet test
```

5. Open the Clarinet console:
```bash
clarinet console
```

## Usage Examples

### Initialize the Contract

After deployment, initialize the contract to authorize the deployer as an issuer:

```clarity
(contract-call? .proLicense initialize)
```

### Add Authorized Issuer

Only the contract owner can authorize entities to issue licenses:

```clarity
(contract-call? .proLicense set-authorized-issuer
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  true
  "State Medical Board")
```

### Register a New License

Authorized issuers can register professional licenses:

```clarity
(contract-call? .proLicense register-license
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; holder
  "Medical Doctor"                              ;; profession
  "MD-123456"                                   ;; license-number
  "California Medical Board"                    ;; issuing-authority
  u1000000                                      ;; issue-date (block height)
  u2000000                                      ;; expiry-date (block height)
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; verification-hash
)
```

### Verify License by Number

Anyone can verify a license using its license number:

```clarity
(contract-call? .proLicense verify-license-by-number
  "MD-123456"
  block-height)
```

Returns:
```clarity
(ok {
  valid: true,
  holder: ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG,
  profession: "Medical Doctor",
  expiry-date: u2000000,
  status: "active"
})
```

### Check License Validity

Verify if a license is currently valid:

```clarity
(contract-call? .proLicense is-license-valid u1 block-height)
;; Returns: (ok true) if valid, (ok false) if invalid/expired
```

### Update License Status

Authorized issuers can update license status:

```clarity
;; Suspend a license
(contract-call? .proLicense update-license-status u1 "suspended")

;; Revoke a license
(contract-call? .proLicense update-license-status u1 "revoked")

;; Reactivate a license
(contract-call? .proLicense update-license-status u1 "active")
```

### Renew a License

Extend the expiry date of an existing license:

```clarity
(contract-call? .proLicense renew-license u1 u3000000)
```

### Get All Licenses for a Holder

Retrieve all license IDs associated with a specific holder:

```clarity
(contract-call? .proLicense get-holder-licenses
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Verify License Hash

Confirm that a verification hash matches the stored hash:

```clarity
(contract-call? .proLicense verify-license-hash
  u1
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef)
```

## Contract Functions Documentation

### Public Functions

#### `initialize()`
Initializes the contract and authorizes the deployer as the first issuer.
- **Access**: Contract owner only
- **Returns**: `(ok bool)`

#### `set-authorized-issuer(issuer, authorized, authority-name)`
Adds or removes an authorized license issuer.
- **Parameters**:
  - `issuer`: principal - Address of the issuer
  - `authorized`: bool - Authorization status
  - `authority-name`: string-ascii 100 - Name of the issuing authority
- **Access**: Contract owner only
- **Returns**: `(ok bool)`

#### `register-license(...)`
Registers a new professional license on-chain.
- **Parameters**:
  - `holder`: principal - License holder's address
  - `profession`: string-ascii 100 - Professional category
  - `license-number`: string-ascii 50 - Unique license identifier
  - `issuing-authority`: string-ascii 100 - Authority name
  - `issue-date`: uint - Issue block height
  - `expiry-date`: uint - Expiry block height
  - `verification-hash`: buff 32 - Cryptographic verification hash
- **Access**: Authorized issuers only
- **Returns**: `(ok uint)` - New license ID

#### `update-license-status(license-id, new-status)`
Updates the status of an existing license.
- **Parameters**:
  - `license-id`: uint - License identifier
  - `new-status`: string-ascii 20 - New status value
- **Access**: Authorized issuers only
- **Returns**: `(ok bool)`

#### `renew-license(license-id, new-expiry-date)`
Renews a license with a new expiry date.
- **Parameters**:
  - `license-id`: uint - License identifier
  - `new-expiry-date`: uint - New expiry block height
- **Access**: Authorized issuers only
- **Returns**: `(ok bool)`

### Read-Only Functions

#### `get-license(license-id)`
Retrieves complete license details by ID.
- **Parameters**: `license-id`: uint
- **Returns**: `(ok (optional license-data))`

#### `get-license-by-number(license-number)`
Retrieves license details by license number.
- **Parameters**: `license-number`: string-ascii 50
- **Returns**: `(ok (optional license-data))`

#### `get-holder-licenses(holder)`
Gets all license IDs for a specific holder.
- **Parameters**: `holder`: principal
- **Returns**: `(ok (optional {license-ids: (list 50 uint)}))`

#### `is-license-valid(license-id, current-block-height)`
Checks if a license is currently valid.
- **Parameters**:
  - `license-id`: uint
  - `current-block-height`: uint
- **Returns**: `(ok bool)`

#### `verify-license-by-number(license-number, current-block-height)`
Verifies a license and returns validation details.
- **Parameters**:
  - `license-number`: string-ascii 50
  - `current-block-height`: uint
- **Returns**: `(ok validation-result)` or `(err uint)`

#### `is-authorized-issuer(issuer)`
Checks if an address is an authorized issuer.
- **Parameters**: `issuer`: principal
- **Returns**: `(ok bool)`

#### `get-license-count()`
Returns the total number of registered licenses.
- **Returns**: `(ok uint)`

#### `verify-license-hash(license-id, verification-hash)`
Verifies if a hash matches the stored verification hash.
- **Parameters**:
  - `license-id`: uint
  - `verification-hash`: buff 32
- **Returns**: `(ok bool)`

## Deployment Guide

### Local Deployment (Devnet)

1. Configure the contract in `Clarinet.toml`
2. Start the local devnet:
```bash
clarinet integrate
```

3. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`
2. Ensure you have testnet STX tokens
3. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Review and audit the contract thoroughly
2. Configure mainnet settings in `settings/Mainnet.toml`
3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Initialize the contract:
```bash
stx call_contract_func <contract-address> proLicense initialize
```

### Post-Deployment Steps

1. Call `initialize()` to set up the contract owner as the first authorized issuer
2. Add additional authorized issuers using `set-authorized-issuer()`
3. Document the contract address for integration partners
4. Set up monitoring for contract events and transactions

## Security Notes

### Access Control
- **Contract Owner**: Has exclusive rights to add/remove authorized issuers
- **Authorized Issuers**: Can register, update, and renew licenses
- **Public Read Access**: Anyone can verify licenses and query data

### Best Practices

1. **Verification Hash**: Always generate verification hashes off-chain using a standardized process to link on-chain records with official documents

2. **Issuer Authorization**: Carefully vet all authorized issuers. Revoke authorization immediately if an issuer is compromised

3. **License Numbers**: Use unique, collision-resistant license number formats specific to each profession and jurisdiction

4. **Expiry Dates**: Express dates as Stacks block heights. Consider approximately 4,383 blocks per month for planning

5. **Status Updates**: Document all status changes off-chain for audit purposes

6. **Hash Generation**: Use SHA-256 for verification hashes. Include:
   - License holder identity
   - License number
   - Issue date
   - Official seal or signature

### Known Limitations

- Maximum 50 licenses per holder address
- License numbers limited to 50 ASCII characters
- Status updates do not maintain history on-chain
- No built-in appeal or dispute resolution mechanism
- Block height-based expiry may not align perfectly with calendar dates

### Audit Recommendations

Before production deployment:
- Conduct a professional security audit
- Implement comprehensive unit and integration tests
- Test all authorization pathways
- Verify gas costs for all operations
- Test edge cases (expired licenses, revoked issuers, etc.)
- Simulate high-volume usage scenarios

## License

[Specify your license here]

## Contributing

[Add contribution guidelines if accepting contributions]

## Support

For issues, questions, or contributions, please [specify contact method or issue tracker].

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language.
