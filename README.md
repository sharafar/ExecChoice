# ExecChoice

On-chain voting mechanism for C-suite appointments and strategic corporate decisions with time-locked execution and stakeholder delegation functionality.

## Overview

ExecChoice is a decentralized governance smart contract built on the Stacks blockchain using Clarity. It enables organizations to conduct transparent, verifiable voting for executive appointments and strategic business decisions while maintaining security through time-locked execution and stakeholder-based voting power delegation.

## Features

### Stakeholder Management
- Register stakeholders with configurable voting power
- Update stakeholder voting power dynamically
- Activate/deactivate stakeholders without losing historical data
- Track stakeholder registration timestamps

### Voting Power Delegation
- Delegate voting power to trusted stakeholders
- Cycle detection to prevent circular delegations
- Self-delegation prevention
- Revocable delegation at any time

### Proposal System
- **C-Suite Appointment Proposals**: Nominate candidates for executive positions
- **Strategic Decision Proposals**: Vote on business strategies and initiatives
- **Policy Change Proposals**: Modify organizational policies (type defined)
- Configurable voting duration (1-30 days)
- Proposal cancellation by proposer or admin

### Time-Locked Execution
- Mandatory 2-day timelock after proposal passes
- Prevents rushed execution of critical decisions
- Allows stakeholders time to prepare for changes

### Governance Parameters
- Configurable quorum (default: 30%)
- Adjustable pass threshold (default: 51% majority)
- Admin-controlled parameter updates

## Technical Specifications

| Parameter | Value | Description |
|-----------|-------|-------------|
| Blockchain | Stacks | Bitcoin L2 with smart contracts |
| Language | Clarity | Decidable smart contract language |
| Min Voting Duration | 144 blocks | Approximately 1 day |
| Max Voting Duration | 4320 blocks | Approximately 30 days |
| Timelock Duration | 288 blocks | Approximately 2 days |
| Default Quorum | 30% | Minimum participation required |
| Default Pass Threshold | 51% | Majority required to pass |

### Proposal Status Codes

| Code | Status | Description |
|------|--------|-------------|
| 1 | Active | Voting in progress |
| 2 | Passed | Voting ended, proposal approved |
| 3 | Rejected | Voting ended, proposal denied |
| 4 | Executed | Proposal has been executed |
| 5 | Cancelled | Proposal was cancelled |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u102 | ERR-PROPOSAL-EXPIRED | Voting period has ended |
| u103 | ERR-PROPOSAL-NOT-ACTIVE | Proposal is not in active status |
| u104 | ERR-ALREADY-VOTED | Caller has already voted |
| u105 | ERR-NO-VOTING-POWER | Caller has no voting power |
| u106 | ERR-TIMELOCK-NOT-EXPIRED | Timelock period not yet complete |
| u107 | ERR-ALREADY-EXECUTED | Proposal was already executed |
| u108 | ERR-PROPOSAL-NOT-PASSED | Proposal did not pass voting |
| u109 | ERR-INVALID-PROPOSAL-TYPE | Invalid proposal type specified |
| u110 | ERR-CANNOT-DELEGATE-TO-SELF | Cannot delegate to yourself |
| u111 | ERR-DELEGATION-CYCLE | Delegation would create a cycle |
| u112 | ERR-INVALID-DURATION | Voting duration out of range |
| u113 | ERR-STAKEHOLDER-EXISTS | Stakeholder already registered |
| u114 | ERR-STAKEHOLDER-NOT-FOUND | Stakeholder not in registry |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/ExecChoice.git
cd ExecChoice
```

2. Install dependencies:
```bash
cd ExecChoice_contract
npm install
```

3. Run tests:
```bash
clarinet test
```

4. Start local development console:
```bash
clarinet console
```

## Usage Examples

### Registering Stakeholders (Admin Only)

```clarity
;; Register a stakeholder with 100 voting power
(contract-call? .ExecChoice register-stakeholder 'ST1STAKEHOLDER1... u100)

;; Register another stakeholder with 50 voting power
(contract-call? .ExecChoice register-stakeholder 'ST2STAKEHOLDER2... u50)
```

### Delegating Voting Power

```clarity
;; Delegate your voting power to another stakeholder
(contract-call? .ExecChoice delegate-to 'ST1DELEGATEE...)

;; Remove your delegation
(contract-call? .ExecChoice remove-delegation)
```

### Creating Proposals

```clarity
;; Create a C-Suite appointment proposal (144 blocks = ~1 day voting)
(contract-call? .ExecChoice create-csuite-proposal
    "Appoint New CEO"
    "Proposal to appoint Jane Doe as Chief Executive Officer effective Q2 2024"
    'ST1CANDIDATE...
    u144)

;; Create a strategic decision proposal
(contract-call? .ExecChoice create-strategic-proposal
    "Expand to European Market"
    "Strategic initiative to establish operations in EU markets starting Q3 2024"
    u288)
```

### Voting on Proposals

```clarity
;; Vote in favor of proposal #1
(contract-call? .ExecChoice vote u1 true)

;; Vote against proposal #2
(contract-call? .ExecChoice vote u2 false)
```

### Finalizing and Executing Proposals

```clarity
;; Finalize proposal after voting ends
(contract-call? .ExecChoice finalize-proposal u1)

;; Execute proposal after timelock expires
(contract-call? .ExecChoice execute-proposal u1)
```

### Reading Contract State

```clarity
;; Get proposal details
(contract-call? .ExecChoice get-proposal u1)

;; Get stakeholder information
(contract-call? .ExecChoice get-stakeholder 'ST1STAKEHOLDER...)

;; Check effective voting power
(contract-call? .ExecChoice get-effective-voting-power 'ST1STAKEHOLDER...)

;; Get governance parameters
(contract-call? .ExecChoice get-governance-params)

;; Check if proposal reached quorum
(contract-call? .ExecChoice has-reached-quorum u1)

;; Check if timelock has expired
(contract-call? .ExecChoice is-timelock-expired u1)
```

## Contract Functions Documentation

### Public Functions

#### Stakeholder Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-stakeholder` | `(stakeholder principal) (voting-power uint)` | Register a new stakeholder with voting power (admin only) |
| `update-stakeholder-power` | `(stakeholder principal) (new-power uint)` | Update existing stakeholder's voting power (admin only) |
| `deactivate-stakeholder` | `(stakeholder principal)` | Deactivate a stakeholder, removing their voting power (admin only) |

#### Delegation

| Function | Parameters | Description |
|----------|------------|-------------|
| `delegate-to` | `(delegatee principal)` | Delegate your voting power to another stakeholder |
| `remove-delegation` | None | Remove your current delegation |

#### Proposal Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-csuite-proposal` | `(title string-ascii 100) (description string-ascii 500) (candidate principal) (voting-duration uint)` | Create a C-suite appointment proposal |
| `create-strategic-proposal` | `(title string-ascii 100) (description string-ascii 500) (voting-duration uint)` | Create a strategic decision proposal |
| `vote` | `(proposal-id uint) (vote-for bool)` | Cast a vote on an active proposal |
| `finalize-proposal` | `(proposal-id uint)` | Finalize voting and determine outcome |
| `execute-proposal` | `(proposal-id uint)` | Execute a passed proposal after timelock |
| `cancel-proposal` | `(proposal-id uint)` | Cancel an active proposal (proposer or admin) |

#### Governance Configuration

| Function | Parameters | Description |
|----------|------------|-------------|
| `set-quorum-percentage` | `(new-quorum uint)` | Set quorum percentage (10-100%, admin only) |
| `set-pass-threshold` | `(new-threshold uint)` | Set pass threshold (51-100%, admin only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-stakeholder` | `(stakeholder principal)` | Stakeholder data or none |
| `get-proposal` | `(proposal-id uint)` | Proposal data or none |
| `get-vote-record` | `(proposal-id uint) (voter principal)` | Vote record or none |
| `get-delegation` | `(delegator principal)` | Delegatee principal or none |
| `get-effective-voting-power` | `(voter principal)` | Effective voting power (uint) |
| `get-total-voting-power` | None | Total system voting power |
| `get-proposal-count` | None | Current proposal counter |
| `get-governance-params` | None | All governance parameters |
| `has-reached-quorum` | `(proposal-id uint)` | Boolean quorum status |
| `get-proposal-status-name` | `(status-code uint)` | Human-readable status |
| `is-timelock-expired` | `(proposal-id uint)` | Boolean timelock status |

## Deployment Guide

### Testnet Deployment

1. Configure your deployment settings in `settings/Devnet.toml`:
```toml
[network]
name = "testnet"
deployment_fee_rate = 10

[accounts.deployer]
mnemonic = "<your-testnet-mnemonic>"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Audit the contract code
3. Configure mainnet settings in `settings/Mainnet.toml`
4. Deploy with care:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Setup

1. Register initial stakeholders:
```clarity
(contract-call? .ExecChoice register-stakeholder 'SP1FOUNDER... u1000)
(contract-call? .ExecChoice register-stakeholder 'SP2BOARD-MEMBER... u500)
```

2. Configure governance parameters if needed:
```clarity
(contract-call? .ExecChoice set-quorum-percentage u40)  ;; 40% quorum
(contract-call? .ExecChoice set-pass-threshold u67)     ;; 2/3 majority
```

## Security Notes

### Access Control
- Contract owner is set to the deployer address (`tx-sender` at deployment)
- Only the contract owner can register/modify stakeholders and update governance parameters
- Proposals can only be cancelled by the proposer or contract owner

### Voting Integrity
- Each stakeholder can only vote once per proposal
- Votes are weighted by voting power at time of voting
- Delegated voting power cannot be used by the delegator
- Delegation cycles are prevented through validation

### Time-Based Security
- Minimum 1-day voting period prevents rushed votes
- Maximum 30-day voting period prevents indefinite proposals
- 2-day timelock after passing allows stakeholders to prepare
- Block height is used for timing (approximately 10 minutes per block)

### Best Practices
- Store the contract owner private key securely (hardware wallet recommended)
- Conduct a professional security audit before mainnet deployment
- Start with conservative governance parameters
- Monitor proposal activity and voting patterns
- Consider implementing emergency pause functionality for production use

### Known Limitations
- Delegation is single-level only (no chained delegation)
- Voting power is fixed at vote time (no snapshot mechanism)
- No built-in quorum adjustment for voter turnout
- Execution is a marker only - actual execution logic must be implemented externally

## Project Structure

```
ExecChoice/
├── ExecChoice_contract/
│   ├── contracts/
│   │   └── ExecChoice.clar      # Main contract
│   ├── tests/                    # Test files
│   ├── settings/                 # Deployment configurations
│   ├── Clarinet.toml            # Clarinet configuration
│   ├── package.json             # Node.js dependencies
│   ├── tsconfig.json            # TypeScript configuration
│   └── vitest.config.js         # Test runner configuration
├── .gitignore
└── README.md
```

## Testing

Run the test suite:
```bash
cd ExecChoice_contract
clarinet test
```

Run tests with coverage:
```bash
clarinet test --coverage
```

Run specific test file:
```bash
clarinet test tests/ExecChoice.test.ts
```

## License

This project is licensed under the MIT License. See the LICENSE file for details.

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/new-feature`)
3. Commit your changes (`git commit -am 'Add new feature'`)
4. Push to the branch (`git push origin feature/new-feature`)
5. Create a Pull Request

## Support

For questions, issues, or feature requests, please open an issue on the GitHub repository.
