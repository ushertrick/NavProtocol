# NavProtocol

Self-piloting vehicle protocol delivering synthetic exposure to autonomous navigation systems proliferation, driverless infrastructure readiness, and mobility automation milestones.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions Documentation](#contract-functions-documentation)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

NavProtocol is a decentralized finance (DeFi) protocol built on the Stacks blockchain using the Clarity smart contract language. The protocol enables users to gain synthetic exposure to the growth and development of autonomous vehicle technology through three distinct exposure categories:

1. **Autonomous Vehicle Proliferation** - Tracks adoption and deployment of self-driving vehicles
2. **Driverless Infrastructure Readiness** - Monitors infrastructure development supporting autonomous mobility
3. **Mobility Automation Milestones** - Follows key technological achievements in vehicle automation

## Features

### Dual Token System
- **NAV Token**: Protocol governance and utility token with 6 decimal precision
- **Synthetic Exposure Token (synth-exposure)**: Represents leveraged positions in exposure indices

### Synthetic Exposure Positions
- Open leveraged positions (up to 5x) on autonomous navigation indices
- Automatic profit/loss calculation based on index movements
- Position locking mechanism (~24 hours) to prevent flash loan attacks
- Protocol fee of 0.5% (50 basis points) on transactions

### Milestone Tracking System
- Define and track autonomous navigation industry milestones
- Milestones automatically impact relevant exposure indices when achieved
- Configurable impact factors for each milestone

### Staking Mechanism
- Stake NAV tokens to participate in protocol governance
- Track staking duration and rewards

### Administrative Controls
- Multi-admin system with owner and administrator roles
- Protocol pause functionality for emergency situations
- Treasury management for protocol fees

## Technical Specifications

| Parameter | Value |
|-----------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Token Symbol | NAV |
| Token Decimals | 6 |
| Protocol Fee | 0.5% (50 bps) |
| Maximum Leverage | 5x |
| Minimum Position Size | 1,000,000 (1 NAV) |
| Lock Period | 144 blocks (~24 hours) |

### Exposure Type Identifiers

| Type | ID | Description |
|------|-----|-------------|
| AV Proliferation | 1 | Autonomous Vehicle Proliferation |
| Infrastructure | 2 | Driverless Infrastructure Readiness |
| Automation | 3 | Mobility Automation Milestones |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-INVALID-AMOUNT | Invalid amount specified |
| u102 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| u103 | ERR-POSITION-NOT-FOUND | Position does not exist |
| u104 | ERR-MILESTONE-NOT-FOUND | Milestone does not exist |
| u105 | ERR-POSITION-ALREADY-EXISTS | Position already exists |
| u106 | ERR-INVALID-MILESTONE | Invalid milestone operation |
| u107 | ERR-MILESTONE-NOT-ACTIVE | Milestone is not active |
| u108 | ERR-POSITION-LOCKED | Position is still locked |
| u109 | ERR-INVALID-EXPOSURE-TYPE | Invalid exposure type specified |
| u110 | ERR-OVERFLOW | Arithmetic overflow |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for mainnet/testnet deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/NavProtocol.git
cd NavProtocol
```

2. Install dependencies:
```bash
cd NavProtocol_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

### Project Structure

```
NavProtocol/
├── NavProtocol_contract/
│   ├── contracts/
│   │   └── NavProtocol.clar    # Main smart contract
│   ├── tests/                   # Test files
│   ├── settings/                # Deployment settings
│   ├── Clarinet.toml           # Clarinet configuration
│   ├── package.json            # Node.js dependencies
│   └── vitest.config.js        # Test configuration
└── README.md
```

## Usage Examples

### Initialize the Protocol

```clarity
;; Owner initializes with 1 billion NAV tokens
(contract-call? .NavProtocol initialize u1000000000000000)
```

### Open a Synthetic Exposure Position

```clarity
;; Open a 2x leveraged position on AV Proliferation with 100 NAV collateral
(contract-call? .NavProtocol open-position u1 u100000000 u2)

;; Parameters:
;; - exposure-type: u1 (AV Proliferation)
;; - collateral: u100000000 (100 NAV tokens with 6 decimals)
;; - leverage: u2 (2x leverage)
```

### Close a Position

```clarity
;; Close position ID 1
(contract-call? .NavProtocol close-position u1)
```

### Stake NAV Tokens

```clarity
;; Stake 500 NAV tokens
(contract-call? .NavProtocol stake u500000000)

;; Unstake 250 NAV tokens
(contract-call? .NavProtocol unstake u250000000)
```

### Query Protocol Statistics

```clarity
;; Get all exposure indices
(contract-call? .NavProtocol get-all-indices)
;; Returns: { av-proliferation: uint, infrastructure: uint, automation: uint }

;; Get protocol statistics
(contract-call? .NavProtocol get-protocol-stats)
;; Returns: { total-positions, total-exposure-value, milestone-count, treasury, paused }

;; Check position PnL
(contract-call? .NavProtocol get-position-pnl 'SP2... u1)
```

### Administrative Functions

```clarity
;; Add a new milestone (admin only)
(contract-call? .NavProtocol add-milestone
    "Level 4 Autonomy Approval"
    "NHTSA approves Level 4 autonomous vehicles for public roads"
    u100000
    u500  ;; 5% impact on index
    u1    ;; AV Proliferation exposure type
)

;; Mark milestone as achieved
(contract-call? .NavProtocol achieve-milestone u1)

;; Update index value (for oracle integration)
(contract-call? .NavProtocol update-index u1 u1500000)
```

## Contract Functions Documentation

### Public Functions

#### `initialize`
```clarity
(define-public (initialize (initial-supply uint))
```
Initializes the protocol with the specified initial NAV token supply. Can only be called by the contract owner.

#### `open-position`
```clarity
(define-public (open-position (exposure-type uint) (collateral uint) (leverage uint))
```
Opens a new synthetic exposure position. Transfers collateral, deducts protocol fee, mints synthetic exposure tokens, and creates a locked position.

**Parameters:**
- `exposure-type`: 1 (AV Proliferation), 2 (Infrastructure), or 3 (Automation)
- `collateral`: Amount of NAV tokens to collateralize (minimum 1,000,000)
- `leverage`: Multiplier from 1x to 5x

#### `close-position`
```clarity
(define-public (close-position (position-id uint))
```
Closes an active position after the lock period. Calculates PnL based on index movement, burns synthetic tokens, and returns collateral plus/minus profits/losses.

#### `stake`
```clarity
(define-public (stake (amount uint))
```
Stakes NAV tokens in the protocol.

#### `unstake`
```clarity
(define-public (unstake (amount uint))
```
Withdraws staked NAV tokens.

#### `add-milestone`
```clarity
(define-public (add-milestone (name ...) (description ...) (target-date uint) (impact-factor uint) (exposure-type uint))
```
Creates a new milestone entry. Admin only.

#### `achieve-milestone`
```clarity
(define-public (achieve-milestone (milestone-id uint))
```
Marks a milestone as achieved and updates the corresponding exposure index. Admin only.

#### `transfer`
```clarity
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
```
Transfers NAV tokens between accounts with optional memo.

### Read-Only Functions

| Function | Returns | Description |
|----------|---------|-------------|
| `get-balance` | uint | NAV token balance for an account |
| `get-exposure-balance` | uint | Synthetic exposure token balance |
| `get-position` | tuple | Position details by owner and ID |
| `get-user-position-count` | uint | Number of positions for a user |
| `get-milestone` | tuple | Milestone details by ID |
| `get-stake-info` | tuple | Staking information for a user |
| `get-all-indices` | tuple | Current values of all exposure indices |
| `get-index` | uint | Specific index value by exposure type |
| `get-protocol-stats` | tuple | Protocol-wide statistics |
| `get-position-pnl` | tuple | Current PnL for a position |
| `is-paused` | bool | Protocol pause status |
| `get-name` | string | Token name ("NavProtocol Token") |
| `get-symbol` | string | Token symbol ("NAV") |
| `get-decimals` | uint | Token decimals (6) |
| `get-total-supply` | uint | Total NAV token supply |
| `is-administrator` | bool | Check if address has admin rights |

### Administrative Functions

| Function | Access | Description |
|----------|--------|-------------|
| `add-administrator` | Owner | Grant admin privileges |
| `remove-administrator` | Owner | Revoke admin privileges |
| `set-protocol-paused` | Admin | Pause/unpause protocol |
| `update-index` | Admin | Manually update exposure index |
| `withdraw-treasury` | Owner | Withdraw accumulated fees |

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`:
```toml
[network]
name = "testnet"
deployment_fee_rate = 10

[accounts.deployer]
mnemonic = "your twelve word mnemonic phrase here"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Generate and review deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Apply deployment:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Checklist

1. Verify contract deployment on explorer
2. Initialize protocol with `initialize` function
3. Add initial administrators if needed
4. Set initial milestone entries
5. Verify all indices are properly initialized

## Security Notes

### Access Control
- **Owner-only functions**: `initialize`, `add-administrator`, `remove-administrator`, `withdraw-treasury`
- **Admin functions**: `set-protocol-paused`, `add-milestone`, `achieve-milestone`, `update-index`
- The contract owner is immutably set to the deploying address

### Position Safety
- Positions are locked for 144 blocks (~24 hours) to prevent flash loan attacks
- Minimum position size of 1 NAV token prevents dust attacks
- Maximum leverage capped at 5x to limit systemic risk

### Protocol Safeguards
- Emergency pause functionality allows admins to halt operations
- Fee collection (0.5%) ensures protocol sustainability
- Treasury withdrawal restricted to owner only

### Recommendations

1. **Multi-sig Deployment**: Deploy from a multi-signature wallet for mainnet
2. **Gradual Rollout**: Start with conservative parameters and adjust based on usage
3. **Oracle Integration**: For production, integrate reliable price oracles for index updates
4. **Audit**: Conduct a professional security audit before mainnet deployment
5. **Monitoring**: Implement off-chain monitoring for unusual activity
6. **Rate Limiting**: Consider implementing rate limits for position creation

### Known Limitations

- Index updates are admin-controlled; consider decentralized oracle integration
- No built-in liquidation mechanism for underwater positions
- Position PnL calculations use integer arithmetic (may have rounding effects)
- Lock period is fixed; consider making it configurable

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

For questions, issues, or contributions, please open an issue on the repository or contact the development team.
