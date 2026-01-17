# EnergyDAO

Decentralized energy transition governance contract enabling community voting on green energy adoption and emission reduction targets with escrow-locked implementation funding.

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

EnergyDAO is a Clarity smart contract deployed on the Stacks blockchain that empowers communities to collectively govern energy transition initiatives. Through a transparent voting mechanism and secure escrow funding system, DAO members can propose, vote on, and fund green energy projects and emission reduction targets.

## Features

### Governance System
- **Decentralized Membership**: Anyone can join the DAO and receive voting power
- **Proposal Creation**: Members can create proposals for energy initiatives
- **Democratic Voting**: All members can vote on active proposals with weighted voting power
- **Quorum Requirements**: Proposals must meet a 30% quorum threshold for finalization

### Proposal Types
- **Green Energy Adoption (Type 1)**: Proposals for adopting renewable energy sources
- **Emission Reduction (Type 2)**: Proposals targeting carbon emission reduction goals
- **Funding Initiatives (Type 3)**: General funding proposals for energy transition projects

### Escrow-Locked Funding
- **Secure Contributions**: Members contribute STX tokens to a shared escrow pool
- **Proposal-Locked Funds**: Required funding is locked when proposals are created
- **Conditional Release**: Funds are only released for approved proposals
- **Automatic Refunds**: Rejected proposals return escrowed funds to the pool

### Voting Mechanism
- **Time-Limited Voting**: Approximately 2-week voting period (2016 blocks)
- **One Vote Per Member**: Prevents double voting on proposals
- **Transparent Results**: Real-time access to voting results and status

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Smart Contract Language | Clarity |
| Version | 1.0.0 |
| Voting Period | 2016 blocks (~2 weeks) |
| Minimum Quorum | 30% |
| Default Voting Power | 100 units |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks permission |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u102 | ERR-PROPOSAL-EXPIRED | Voting period has ended |
| u103 | ERR-PROPOSAL-STILL-ACTIVE | Proposal voting is ongoing |
| u104 | ERR-ALREADY-VOTED | Member has already voted |
| u105 | ERR-INSUFFICIENT-FUNDS | Not enough funds in escrow |
| u106 | ERR-INVALID-AMOUNT | Invalid contribution amount |
| u107 | ERR-PROPOSAL-NOT-APPROVED | Proposal was not approved |
| u108 | ERR-FUNDS-ALREADY-RELEASED | Funds already distributed |
| u109 | ERR-INVALID-TARGET | Invalid proposal type |
| u110 | ERR-MEMBER-EXISTS | Already a DAO member |
| u111 | ERR-NOT-MEMBER | Not a DAO member |
| u112 | ERR-QUORUM-NOT-MET | Quorum threshold not reached |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/EnergyDAO.git
cd EnergyDAO
```

2. Install dependencies:
```bash
cd EnergyDAO_contract
npm install
```

3. Verify the Clarinet configuration:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

Alternatively, use Vitest for TypeScript tests:
```bash
npm test
```

## Usage Examples

### Joining the DAO

```clarity
;; Any user can join the DAO
(contract-call? .EnergyDAO join-dao)
```

### Contributing to Escrow

```clarity
;; Contribute 1000 STX to the DAO escrow pool
(contract-call? .EnergyDAO contribute-to-escrow u1000000000) ;; Amount in microSTX
```

### Creating a Proposal

```clarity
;; Create a green energy adoption proposal
(contract-call? .EnergyDAO create-proposal
    "Solar Panel Installation"                           ;; title
    "Install solar panels on community buildings..."     ;; description
    u1                                                   ;; proposal-type (1 = Green Energy)
    u50                                                  ;; target-value (e.g., 50% adoption)
    u500000000                                           ;; funding-required in microSTX
)
```

### Voting on a Proposal

```clarity
;; Vote YES on proposal #1
(contract-call? .EnergyDAO vote u1 true)

;; Vote NO on proposal #1
(contract-call? .EnergyDAO vote u1 false)
```

### Finalizing a Proposal

```clarity
;; Finalize proposal after voting period ends
(contract-call? .EnergyDAO finalize-proposal u1)
```

### Releasing Funds

```clarity
;; Release funds for approved proposal to implementation address
(contract-call? .EnergyDAO release-funds u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Reading Proposal Data

```clarity
;; Get proposal details
(contract-call? .EnergyDAO get-proposal u1)

;; Check voting results
(contract-call? .EnergyDAO get-voting-results u1)

;; Check if proposal is still active
(contract-call? .EnergyDAO is-proposal-active u1)
```

## Contract Functions

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `join-dao` | None | Register as a DAO member with default voting power |
| `contribute-to-escrow` | `amount: uint` | Contribute STX to the shared escrow pool |
| `create-proposal` | `title, description, proposal-type, target-value, funding-required` | Create a new proposal for voting |
| `vote` | `proposal-id: uint, vote-for: bool` | Cast a vote on an active proposal |
| `finalize-proposal` | `proposal-id: uint` | Finalize a proposal after voting period ends |
| `release-funds` | `proposal-id: uint, recipient: principal` | Release escrowed funds for approved proposals |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-proposal` | `proposal-id: uint` | Full proposal details or none |
| `get-member` | `member: principal` | Member info (voting power, join date) |
| `get-vote` | `proposal-id: uint, voter: principal` | Vote record for a specific voter |
| `get-proposal-count` | None | Total number of proposals created |
| `get-total-members` | None | Total number of DAO members |
| `get-escrow-balance` | None | Current unallocated escrow balance |
| `get-proposal-escrow` | `proposal-id: uint` | Escrowed funds for a specific proposal |
| `is-proposal-active` | `proposal-id: uint` | Whether proposal is still accepting votes |
| `get-voting-results` | `proposal-id: uint` | Voting tallies and status |
| `check-is-member` | `address: principal` | Boolean membership check |

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
cd EnergyDAO_contract
clarinet console
```

2. Test contract functions interactively in the REPL.

### Testnet Deployment

1. Configure your deployment settings in `settings/Devnet.toml` or `settings/Testnet.toml`.

2. Ensure you have testnet STX in your deployer wallet.

3. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Update `settings/Mainnet.toml` with production settings.

2. Generate and review deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Apply deployment (requires mainnet STX for transaction fees):
```bash
clarinet deployments apply --mainnet
```

4. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/).

## Security Notes

### Access Control
- Only registered DAO members can create proposals, vote, and contribute to escrow
- Fund release is restricted to proposal creators and the contract owner
- Members can only vote once per proposal

### Fund Safety
- All contributions are held in the contract's escrow system
- Funds are locked per-proposal during the voting period
- Rejected proposals automatically return funds to the shared escrow pool
- Approved proposals require explicit release action to transfer funds

### Voting Integrity
- Double voting is prevented through vote tracking maps
- Voting is only allowed during the active voting period
- Proposals require 30% quorum to be finalized
- Results are determined by simple majority of voting power

### Best Practices
- Verify proposal details before voting
- Ensure sufficient escrow balance before creating funded proposals
- Wait for voting period to complete before finalizing proposals
- Review recipient address carefully before releasing funds

### Known Limitations
- Voting power is fixed at registration (100 units per member)
- No delegation mechanism for voting power
- Proposals cannot be modified after creation
- No emergency pause functionality

## Project Structure

```
EnergyDAO/
├── README.md
├── .gitignore
└── EnergyDAO_contract/
    ├── Clarinet.toml
    ├── package.json
    ├── tsconfig.json
    ├── vitest.config.js
    ├── contracts/
    │   └── EnergyDAO.clar
    ├── settings/
    │   └── [deployment configs]
    └── tests/
        └── [test files]
```

## License

This project is open source. Please review the license file for terms of use.

---

Built on [Stacks](https://www.stacks.co/) | Powered by [Clarity](https://clarity-lang.org/)
