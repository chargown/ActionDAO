# ActionDAO

A decentralized governance platform for climate policy voting and carbon reduction strategies built on the Stacks blockchain. ActionDAO enables participatory governance for environmental action prioritization using oracle-fed emissions data.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

ActionDAO is a Clarity smart contract that facilitates democratic decision-making for climate policies. The platform allows community members to:

- Propose carbon reduction strategies
- Vote on environmental policies with stake-weighted voting power
- Track real-time emissions data through authorized oracles
- Prioritize action categories based on historical success rates

The contract integrates oracle-fed emissions data to ensure proposals are grounded in current environmental metrics, enabling data-driven policy decisions.

## Features

### Membership and Governance
- **Open Membership**: Any address can join the DAO and participate in governance
- **Stake-Weighted Voting**: Members can increase their voting power through additional stake
- **Member Statistics Tracking**: Track proposals created and votes cast per member

### Proposal System
- **Climate Policy Proposals**: Create proposals with title, description, category, and target reduction
- **Time-Bound Voting**: Proposals have a fixed voting duration (~1 week / 1008 blocks)
- **Emissions Snapshots**: Each proposal captures current emissions data for context
- **Quorum Requirements**: 30% of total voting power required for valid outcomes

### Oracle Integration
- **Authorized Oracles**: Contract owner can manage trusted data providers
- **Emissions Data Feed**: Oracles submit current emissions levels with source attribution
- **Historical Tracking**: Complete emissions history stored by block height
- **Baseline Comparison**: Automatic calculation of emissions reduction percentages

### Priority Scoring
- **Category Tracking**: Action categories maintain priority scores
- **Success-Based Weighting**: Categories with more passed proposals gain higher priority
- **Dynamic Updates**: Scores adjust as proposals are finalized

## Technical Specifications

| Parameter | Value |
|-----------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Voting Duration | 1008 blocks (~1 week) |
| Quorum Percentage | 30% |
| Minimum Proposal Stake | 1,000,000 microSTX |

### Proposal Status Codes

| Status | Code | Description |
|--------|------|-------------|
| Active | 1 | Proposal is open for voting |
| Passed | 2 | Proposal met quorum and majority voted for |
| Rejected | 3 | Proposal failed quorum or majority voted against |
| Executed | 4 | Passed proposal has been executed |

### Error Codes

| Error | Code | Description |
|-------|------|-------------|
| ERR-NOT-AUTHORIZED | u100 | Caller lacks required permissions |
| ERR-ALREADY-VOTED | u101 | Member has already voted on proposal |
| ERR-PROPOSAL-NOT-FOUND | u102 | Proposal ID does not exist |
| ERR-PROPOSAL-EXPIRED | u103 | Voting period has ended |
| ERR-PROPOSAL-ACTIVE | u104 | Proposal is still active |
| ERR-INVALID-PROPOSAL | u105 | Invalid proposal parameters |
| ERR-NOT-ORACLE | u106 | Caller is not an authorized oracle |
| ERR-INVALID-EMISSIONS-DATA | u107 | Submitted emissions data is invalid |
| ERR-ALREADY-MEMBER | u108 | Address is already a DAO member |
| ERR-NOT-MEMBER | u109 | Address is not a DAO member |
| ERR-INSUFFICIENT-STAKE | u110 | Stake amount is below minimum |
| ERR-PROPOSAL-NOT-ENDED | u111 | Voting period has not ended yet |
| ERR-ALREADY-FINALIZED | u112 | Proposal has already been finalized |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/ActionDAO.git
cd ActionDAO/ActionDAO_contract
```

2. Install dependencies:
```bash
npm install
```

3. Verify the installation:
```bash
clarinet check
```

### Running Tests

Execute the test suite:
```bash
clarinet test
```

Or using Vitest:
```bash
npm test
```

## Usage Examples

### Joining the DAO

```clarity
;; Any address can join the DAO
(contract-call? .ActionDAO join-dao)
```

### Increasing Voting Power

```clarity
;; Increase your stake by 100 voting power units
(contract-call? .ActionDAO increase-stake u100)
```

### Creating a Proposal

```clarity
;; Create a climate policy proposal
(contract-call? .ActionDAO create-proposal
    "Renewable Energy Transition"
    "Proposal to prioritize solar and wind energy adoption in municipal operations, targeting 50% renewable energy by 2030."
    "renewable-energy"
    u50
)
```

### Casting a Vote

```clarity
;; Vote in favor of proposal ID 0
(contract-call? .ActionDAO vote u0 true)

;; Vote against proposal ID 1
(contract-call? .ActionDAO vote u1 false)
```

### Finalizing a Proposal

```clarity
;; Finalize proposal after voting period ends
(contract-call? .ActionDAO finalize-proposal u0)
```

### Oracle Operations (Contract Owner)

```clarity
;; Add an authorized oracle
(contract-call? .ActionDAO add-oracle 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Remove an oracle
(contract-call? .ActionDAO remove-oracle 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Submitting Emissions Data (Authorized Oracle)

```clarity
;; Submit emissions data (in tons CO2 equivalent)
(contract-call? .ActionDAO submit-emissions-data u1000000 "EPA Regional Data Feed")
```

### Reading Contract State

```clarity
;; Get proposal details
(contract-call? .ActionDAO get-proposal u0)

;; Get member information
(contract-call? .ActionDAO get-member 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get current emissions data
(contract-call? .ActionDAO get-current-emissions)

;; Get DAO statistics
(contract-call? .ActionDAO get-dao-stats)

;; Check if proposal is active
(contract-call? .ActionDAO is-proposal-active u0)

;; Get voting results
(contract-call? .ActionDAO get-voting-results u0)

;; Get emissions reduction percentage
(contract-call? .ActionDAO get-emissions-reduction)
```

## Contract Functions

### Public Functions

#### Membership

| Function | Parameters | Description |
|----------|------------|-------------|
| `join-dao` | None | Register as a DAO member with base voting power of 1 |
| `increase-stake` | `additional-power: uint` | Increase voting power by specified amount |

#### Proposals

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-proposal` | `title: string-ascii 100`, `description: string-ascii 500`, `category: string-ascii 50`, `target-reduction: uint` | Create a new climate policy proposal |
| `vote` | `proposal-id: uint`, `vote-for: bool` | Cast a vote on an active proposal |
| `finalize-proposal` | `proposal-id: uint` | Finalize a proposal after voting ends |

#### Oracle Management (Owner Only)

| Function | Parameters | Description |
|----------|------------|-------------|
| `add-oracle` | `oracle: principal` | Authorize an address to submit emissions data |
| `remove-oracle` | `oracle: principal` | Revoke oracle authorization |
| `submit-emissions-data` | `emissions-level: uint`, `data-source: string-ascii 100` | Submit current emissions reading (oracle only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-proposal` | `proposal-id: uint` | Proposal details or none |
| `get-member` | `account: principal` | Member details or none |
| `get-vote` | `proposal-id: uint`, `voter: principal` | Vote details or none |
| `get-current-emissions` | None | Current emissions, baseline, and last update block |
| `get-emissions-reduction` | None | Percentage reduction from baseline |
| `get-action-priority` | `category: string-ascii 50` | Priority data for action category |
| `get-proposal-count` | None | Total number of proposals created |
| `get-dao-stats` | None | Overall DAO statistics |
| `is-proposal-active` | `proposal-id: uint` | Boolean indicating if proposal accepts votes |
| `get-emissions-at-block` | `target-block: uint` | Emissions data at specific block |
| `is-oracle` | `address: principal` | Boolean indicating oracle status |
| `get-voting-results` | `proposal-id: uint` | Voting tallies and quorum status |

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
clarinet console
```

2. The contract will be automatically deployed. Test functions interactively.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Generate and review deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. Add authorized oracles:
```clarity
(contract-call? .ActionDAO add-oracle 'ORACLE_ADDRESS)
```

2. Submit initial emissions baseline through an authorized oracle:
```clarity
(contract-call? .ActionDAO submit-emissions-data u1000000 "Initial Baseline")
```

3. Members can begin joining and creating proposals.

## Security Notes

### Access Control
- **Contract Owner**: The deploying address becomes the permanent contract owner with exclusive rights to manage oracles
- **Oracle Authorization**: Only whitelisted oracles can submit emissions data, preventing data manipulation
- **Member Verification**: All proposal and voting functions require active DAO membership

### Voting Integrity
- **Single Vote Enforcement**: Members can only vote once per proposal, preventing double-voting
- **Time-Locked Voting**: Proposals cannot be finalized until the voting period ends
- **Immutable Votes**: Once cast, votes cannot be changed or retracted
- **Snapshot Protection**: Emissions data is captured at proposal creation time

### Data Validation
- **Input Validation**: Proposal titles must be non-empty, target reductions must be positive
- **Emissions Validation**: Oracle submissions must contain positive emissions values
- **Status Checks**: Functions verify proposal status before allowing operations

### Known Limitations
- **No Vote Delegation**: Members cannot delegate their voting power to others
- **Fixed Voting Duration**: The 1008-block voting period cannot be modified per proposal
- **No Proposal Cancellation**: Once created, proposals cannot be cancelled by the creator
- **Single Owner**: Contract ownership is not transferable

### Recommendations
- Carefully vet oracle addresses before authorization
- Monitor emissions data submissions for anomalies
- Ensure adequate member participation to meet quorum requirements
- Consider implementing a multi-sig pattern for oracle management in production

## Data Structures

### Member Data
```clarity
{
    voting-power: uint,
    joined-at: uint,
    proposals-created: uint,
    votes-cast: uint
}
```

### Proposal Data
```clarity
{
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    target-reduction: uint,
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    status: uint,
    total-voters: uint,
    emissions-snapshot: uint
}
```

### Vote Data
```clarity
{
    vote: bool,
    voting-power: uint,
    voted-at: uint
}
```

### Emissions History Entry
```clarity
{
    emissions-level: uint,
    reported-by: principal,
    data-source: (string-ascii 100)
}
```

### Action Priority Data
```clarity
{
    priority-score: uint,
    last-updated: uint,
    total-proposals: uint,
    successful-proposals: uint
}
```

## License

This project is open source. See the LICENSE file for details.

---

Built on the Stacks blockchain using Clarity smart contracts.
