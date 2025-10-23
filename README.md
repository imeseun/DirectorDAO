# DirectorDAO

A board-level governance framework with compensation voting for the Stacks blockchain. DirectorDAO enables board directors to propose and vote on compensation packages, manage board membership, and execute approved proposals through a decentralized governance system.

## Overview

DirectorDAO is a Clarity smart contract that implements a governance system designed for board-level decision making. The contract allows designated directors to create compensation proposals, vote on them, and execute approved proposals in a transparent and trustless manner.

## Features

- **Board Member Management**: Add and remove directors with owner-controlled access
- **Compensation Proposals**: Directors can propose compensation packages with detailed descriptions
- **Democratic Voting**: Board members vote yes or no on proposals
- **Quorum Requirements**: 51% quorum required for proposal passage
- **Time-Bound Voting**: 24-hour voting periods (144 blocks)
- **Proposal Execution**: Automated STX transfers upon successful proposal passage
- **Vote Tracking**: Complete transparency of voting records
- **Anti-Double Voting**: Prevents directors from voting multiple times on the same proposal

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Voting Duration | 144 blocks | Approximately 24 hours (10 min/block) |
| Quorum Percentage | 51% | Minimum participation required |
| Contract Version | 1.0.0 | Current release version |

### Data Structures

**Directors Map**
```clarity
(define-map directors principal bool)
```

**Proposals Map**
```clarity
(define-map proposals uint {
    proposer: principal,
    recipient: principal,
    amount: uint,
    description: (string-ascii 256),
    start-block: uint,
    end-block: uint,
    yes-votes: uint,
    no-votes: uint,
    executed: bool,
    active: bool
})
```

**Votes Map**
```clarity
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool }
)
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or later
- [Node.js](https://nodejs.org/) v16 or later (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DirectorDAO
```

2. Navigate to the contract directory:
```bash
cd DirectorDAO_contract
```

3. Install dependencies:
```bash
clarinet integrate
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Adding a Board Director

Only the contract owner can add new directors:

```clarity
(contract-call? .DirectorDAO add-director 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Creating a Compensation Proposal

Any director can create a proposal:

```clarity
(contract-call? .DirectorDAO propose-compensation
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; recipient
    u1000000                                        ;; amount in microSTX
    "Q4 2024 compensation for project leadership"   ;; description
)
```

### Voting on a Proposal

Directors vote on proposals using the proposal ID:

```clarity
;; Vote YES
(contract-call? .DirectorDAO vote-on-proposal u0 true)

;; Vote NO
(contract-call? .DirectorDAO vote-on-proposal u0 false)
```

### Closing a Proposal

After the voting period ends, anyone can close the proposal:

```clarity
(contract-call? .DirectorDAO close-proposal u0)
```

### Executing a Passed Proposal

Only the contract owner can execute approved proposals:

```clarity
(contract-call? .DirectorDAO execute-proposal u0)
```

## Contract Functions Documentation

### Public Functions

#### `add-director`
Adds a new board director to the organization.

- **Access**: Contract owner only
- **Parameters**:
  - `new-director` (principal): Address of the new director
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-owner-only (u100)`: Caller is not contract owner
  - `err-already-director (u102)`: Address is already a director

#### `remove-director`
Removes a board director from the organization.

- **Access**: Contract owner only
- **Parameters**:
  - `director` (principal): Address of director to remove
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-owner-only (u100)`: Caller is not contract owner or trying to remove owner
  - `err-not-director (u101)`: Address is not a director

#### `propose-compensation`
Creates a new compensation proposal.

- **Access**: Directors only
- **Parameters**:
  - `recipient` (principal): Address to receive compensation
  - `amount` (uint): Amount in microSTX
  - `description` (string-ascii 256): Proposal description
- **Returns**: `(response uint uint)` - Returns proposal ID
- **Errors**:
  - `err-not-director (u101)`: Caller is not a director
  - `err-invalid-amount (u108)`: Amount is zero

#### `vote-on-proposal`
Cast a vote on an active proposal.

- **Access**: Directors only
- **Parameters**:
  - `proposal-id` (uint): ID of the proposal
  - `vote-yes` (bool): True for yes, false for no
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-not-director (u101)`: Caller is not a director
  - `err-proposal-not-found (u103)`: Proposal doesn't exist
  - `err-already-voted (u104)`: Director already voted
  - `err-voting-closed (u105)`: Voting period has ended

#### `close-proposal`
Closes voting on a proposal after the voting period ends.

- **Access**: Anyone
- **Parameters**:
  - `proposal-id` (uint): ID of the proposal
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-proposal-not-found (u103)`: Proposal doesn't exist
  - `err-voting-closed (u105)`: Already closed or voting period not ended

#### `execute-proposal`
Executes a passed proposal and transfers funds.

- **Access**: Contract owner only
- **Parameters**:
  - `proposal-id` (uint): ID of the proposal
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-owner-only (u100)`: Caller is not contract owner
  - `err-proposal-not-found (u103)`: Proposal doesn't exist
  - `err-already-executed (u107)`: Proposal already executed
  - `err-voting-closed (u105)`: Voting still active
  - `err-proposal-not-passed (u106)`: Proposal didn't meet quorum or majority

### Read-Only Functions

#### `is-board-director`
Checks if an address is a board director.

- **Parameters**: `address` (principal)
- **Returns**: `(response bool uint)`

#### `get-director-count`
Returns the total number of directors.

- **Returns**: `(response uint uint)`

#### `get-proposal`
Retrieves full details of a proposal.

- **Parameters**: `proposal-id` (uint)
- **Returns**: `(response (optional proposal-data) uint)`

#### `get-vote`
Retrieves a specific vote record.

- **Parameters**:
  - `proposal-id` (uint)
  - `voter` (principal)
- **Returns**: `(response (optional vote-data) uint)`

#### `is-voting-active`
Checks if voting is still active for a proposal.

- **Parameters**: `proposal-id` (uint)
- **Returns**: `(response bool uint)`

#### `get-proposal-nonce`
Returns the next proposal ID.

- **Returns**: `(response uint uint)`

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .DirectorDAO is-board-director tx-sender)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure sufficient STX balance for:
   - Contract deployment fees
   - Initial contract funding for compensation payments

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

## Security Notes

### Access Control

- **Owner Privileges**: The contract owner has exclusive rights to:
  - Add and remove directors
  - Execute approved proposals (triggering fund transfers)
  - The owner cannot be removed as a director

- **Director Privileges**: Board directors can:
  - Create compensation proposals
  - Vote on active proposals
  - View all proposal and voting data

### Security Considerations

1. **Single Vote Per Director**: The contract enforces one vote per director per proposal
2. **Time-Locked Voting**: Proposals have fixed voting periods that cannot be extended
3. **Quorum Requirements**: 51% of directors must participate for proposal validity
4. **Execution Controls**: Only the owner can execute proposals, preventing unauthorized transfers
5. **Immutable Votes**: Once cast, votes cannot be changed
6. **Fund Safety**: Contract owner must fund the contract before executing proposals

### Best Practices

- Regularly review and audit director list
- Ensure contract is adequately funded before proposal execution
- Use detailed, clear descriptions for all proposals
- Monitor voting periods to ensure timely participation
- Keep private keys secure, especially for the contract owner account
- Test all operations on testnet before mainnet deployment

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner |
| u101 | err-not-director | Caller is not a board director |
| u102 | err-already-director | Address is already a director |
| u103 | err-proposal-not-found | Proposal ID does not exist |
| u104 | err-already-voted | Director already voted on this proposal |
| u105 | err-voting-closed | Voting period has ended or not started |
| u106 | err-proposal-not-passed | Proposal didn't meet quorum or majority |
| u107 | err-already-executed | Proposal has already been executed |
| u108 | err-invalid-amount | Compensation amount is invalid (zero) |
| u109 | err-invalid-duration | Duration parameter is invalid |

## License

This project is provided as-is for educational and governance purposes.

## Contributing

Contributions are welcome. Please ensure all tests pass before submitting pull requests.

## Support

For questions, issues, or feature requests, please open an issue in the repository.
