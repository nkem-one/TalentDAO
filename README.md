# TalentDAO

Artist community governance platform for creative talent selection and performance opportunity allocation through reputation-weighted voting mechanics.

## Overview

TalentDAO is a decentralized autonomous organization (DAO) built on the Stacks blockchain using Clarity smart contracts. It enables artist communities to collectively govern the selection of creative talent for performance opportunities through a transparent, reputation-weighted voting system.

The platform introduces a meritocratic approach where community members earn reputation over time, and their voting power scales proportionally with their reputation score. This ensures that experienced, trusted community members have greater influence in talent selection decisions.

## Features

### Artist Registration and Profiles
- Self-registration system for artists to join the DAO
- Profile management with name, bio, and specialty fields
- Automatic reputation token allocation upon registration
- Profile update capabilities for existing members
- Artist deactivation (self-service or admin-controlled)

### Reputation System
- Fungible reputation token (SIP-010 compatible)
- Initial reputation grant of 50 tokens upon registration
- Reputation-weighted voting power
- Admin-controlled reputation awards for recognizing contributions
- Tiered access based on reputation thresholds

### Performance Opportunities
- Create opportunities with title, description, and available slots
- Configurable voting periods (block-based deadlines)
- Support for up to 50 nominees per opportunity
- Automatic and manual opportunity closure mechanisms
- Full opportunity lifecycle management

### Governance Voting
- Reputation-weighted vote casting
- Anti-gaming measures (no self-voting, no duplicate votes)
- Transparent vote tracking and tallying
- Nomination system for candidate proposals
- Real-time vote counting with weighted totals

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Token Standard | SIP-010 (Fungible Token) |

### Reputation Thresholds

| Action | Required Reputation |
|--------|---------------------|
| Initial grant (on registration) | 50 |
| Vote on nominations | 10 |
| Create opportunities | 100 |
| Nominate artists | 10 |

### Data Limits

| Field | Maximum Length |
|-------|----------------|
| Artist name | 100 UTF-8 characters |
| Artist bio | 500 UTF-8 characters |
| Specialty | 50 UTF-8 characters |
| Opportunity title | 200 UTF-8 characters |
| Opportunity description | 1000 UTF-8 characters |
| Nominees per opportunity | 50 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_NOT_AUTHORIZED | Caller lacks permission for this action |
| u101 | ERR_ARTIST_EXISTS | Artist already registered |
| u102 | ERR_ARTIST_NOT_FOUND | Artist not found in registry |
| u103 | ERR_OPPORTUNITY_NOT_FOUND | Opportunity does not exist |
| u104 | ERR_ALREADY_VOTED | Vote already cast for this nomination |
| u105 | ERR_VOTING_CLOSED | Voting period has ended |
| u106 | ERR_INVALID_AMOUNT | Invalid numeric value provided |
| u107 | ERR_INSUFFICIENT_REPUTATION | Reputation below required threshold |
| u108 | ERR_OPPORTUNITY_EXISTS | Opportunity already exists |
| u109 | ERR_NOMINATION_EXISTS | Artist already nominated |
| u110 | ERR_NOT_NOMINATED | Artist not nominated for opportunity |
| u111 | ERR_SELF_VOTE | Cannot vote for yourself |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (optional, for deployment)
- Node.js v16+ (for testing utilities)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/TalentDAO.git
cd TalentDAO
```

2. Install Clarinet (if not already installed):
```bash
# macOS
brew install clarinet

# Linux/Windows
# Download from https://github.com/hirosystems/clarinet/releases
```

3. Verify installation:
```bash
clarinet --version
```

4. Check contract syntax:
```bash
cd TalentDAO_contract
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register as an Artist

```clarity
(contract-call? .TalentDAO register-artist
    u"Alice Smith"
    u"Visual artist specializing in digital illustrations and NFT artwork"
    u"Digital Art"
)
;; Returns: (ok true)
;; Artist receives 50 initial reputation tokens
```

### Create a Performance Opportunity

```clarity
;; Requires 100+ reputation
(contract-call? .TalentDAO create-opportunity
    u"Summer Art Festival 2024"
    u"Seeking 3 visual artists for live painting demonstration at the annual summer festival. Selected artists will receive exposure and compensation."
    u3                    ;; 3 available slots
    u1440                 ;; Voting open for ~1440 blocks (~10 days)
)
;; Returns: (ok u1) - the opportunity ID
```

### Nominate an Artist

```clarity
;; Requires 10+ reputation
(contract-call? .TalentDAO nominate-artist
    u1                                      ;; opportunity-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; artist principal
)
;; Returns: (ok true)
```

### Vote for a Nominated Artist

```clarity
;; Requires 10+ reputation, cannot vote for self
(contract-call? .TalentDAO vote-for-artist
    u1                                      ;; opportunity-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; nominee principal
)
;; Returns: (ok u50) - vote weight (your reputation)
```

### Query Artist Information

```clarity
;; Get artist profile
(contract-call? .TalentDAO get-artist 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get artist reputation
(contract-call? .TalentDAO get-reputation 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check if voting is open
(contract-call? .TalentDAO is-voting-open u1)

;; Get nomination vote count
(contract-call? .TalentDAO get-nomination-votes u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions

### Public Functions

#### `register-artist`
```clarity
(register-artist (name (string-utf8 100)) (bio (string-utf8 500)) (specialty (string-utf8 50))) -> (response bool uint)
```
Registers a new artist in the DAO. Creates a profile and mints initial reputation tokens.

#### `create-opportunity`
```clarity
(create-opportunity (title (string-utf8 200)) (description (string-utf8 1000)) (slots uint) (voting-blocks uint)) -> (response uint uint)
```
Creates a new performance opportunity. Requires 100+ reputation. Returns the opportunity ID.

#### `nominate-artist`
```clarity
(nominate-artist (opportunity-id uint) (artist principal)) -> (response bool uint)
```
Nominates an artist for an opportunity. Requires 10+ reputation. Must be before voting deadline.

#### `vote-for-artist`
```clarity
(vote-for-artist (opportunity-id uint) (nominee principal)) -> (response uint uint)
```
Casts a reputation-weighted vote for a nominated artist. Returns vote weight on success.

#### `close-opportunity`
```clarity
(close-opportunity (opportunity-id uint)) -> (response bool uint)
```
Closes voting for an opportunity. Can be called by the creator or anyone after the deadline.

#### `award-reputation`
```clarity
(award-reputation (artist principal) (amount uint)) -> (response bool uint)
```
Awards reputation tokens to an artist. Contract owner only.

#### `update-profile`
```clarity
(update-profile (name (string-utf8 100)) (bio (string-utf8 500)) (specialty (string-utf8 50))) -> (response bool uint)
```
Updates the caller's artist profile information.

#### `deactivate-artist`
```clarity
(deactivate-artist (artist principal)) -> (response bool uint)
```
Deactivates an artist account. Can be called by the artist or contract owner.

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-artist` | `(artist principal)` | `(optional {...})` | Get artist profile |
| `get-reputation` | `(artist principal)` | `uint` | Get reputation balance |
| `get-opportunity` | `(opportunity-id uint)` | `(optional {...})` | Get opportunity details |
| `get-nomination` | `(opportunity-id uint) (artist principal)` | `(optional {...})` | Get nomination info |
| `get-nomination-votes` | `(opportunity-id uint) (artist principal)` | `uint` | Get weighted vote total |
| `get-vote` | `(opportunity-id uint) (voter principal) (nominee principal)` | `(optional {...})` | Get vote record |
| `is-voting-open` | `(opportunity-id uint)` | `bool` | Check if voting is active |
| `get-artist-count` | none | `uint` | Total registered artists |
| `get-opportunity-count` | none | `uint` | Total opportunities created |
| `get-opportunity-nominees` | `(opportunity-id uint)` | `(list 50 principal)` | List of nominees |
| `is-registered` | `(artist principal)` | `bool` | Check registration status |
| `get-reputation-requirements` | none | `{...}` | Get threshold constants |

## Deployment Guide

### Local Development (Devnet)

1. Start the local Stacks node:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure your deployment wallet in `Clarinet.toml`:
```toml
[accounts.deployer]
mnemonic = "your twelve word mnemonic phrase here..."
```

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment on the [Stacks Explorer](https://explorer.stacks.co/?chain=testnet).

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Configure mainnet deployer account
3. Deploy with appropriate STX for transaction fees:
```bash
clarinet deploy --mainnet
```

### Post-Deployment Verification

```bash
# Check contract deployment
curl https://stacks-node-api.mainnet.stacks.co/v2/contracts/interface/<deployer>/<contract-name>
```

## Security Notes

### Access Control
- Contract owner privileges are assigned at deployment (`tx-sender`)
- Only the contract owner can award reputation tokens
- Artists can only modify their own profiles
- Deactivation requires either self-action or owner authorization

### Voting Integrity
- Self-voting is explicitly blocked
- Duplicate votes are prevented through mapping checks
- Votes are immutable once cast
- Voting deadline enforcement uses block height for determinism

### Input Validation
- All string inputs have maximum length constraints
- Numeric inputs are validated for positive values
- Principal existence is verified before operations

### Potential Considerations
- No reputation slashing mechanism currently implemented
- Opportunity winner selection is not automated (requires off-chain determination)
- No delegation or vote proxy system
- Reputation tokens are non-transferable by design (no transfer function exposed)

### Audit Recommendations
- Conduct formal security audit before mainnet deployment
- Test edge cases around voting deadline boundaries
- Verify behavior with maximum nominee lists (50 entries)
- Monitor for potential governance attacks with low initial reputation

## Project Structure

```
TalentDAO/
├── README.md
└── TalentDAO_contract/
    └── contracts/
        └── TalentDAO.clar
```

## License

This project is open source. Please review the license file for terms of use.

## Contributing

Contributions are welcome. Please submit issues and pull requests through the project repository.

## Support

For questions and support, please open an issue in the repository or contact the development team.
