# Independent Music Producer Cooperative

A decentralized autonomous organization built on the Stacks blockchain for managing collaborative music production, artist memberships, album funding, royalty distribution, and equipment sharing.

## Overview

The Independent Music Producer Cooperative enables a community of music artists and producers to collectively fund album production projects, manage royalties transparently, and make democratic decisions through blockchain-based governance. The smart contract handles artist onboarding, album lifecycle management, investment tracking, and equitable royalty distribution.

## Features

### Artist Membership Management
- Register new artists with assigned equity stake points
- Track cumulative investment contributions
- Maintain active/inactive membership status
- Prevent duplicate registrations
- Enforce minimum artist thresholds
- Maximum individual equity share cap (40%)

### Album Production System
- Create album production projects with funding goals
- Multi-phase lifecycle: FUNDING, ACTIVE
- Track investments from multiple artists
- Record and distribute royalty earnings
- Set production deadlines and duration limits
- Automated status transitions upon full funding

### Royalty Distribution
- Record royalty earnings from album releases
- Calculate proportional shares based on investments
- Track distribution history per album
- Prevent duplicate distributions
- Transparent accounting ledger

### Democratic Governance
- Propose motions for cooperative management
- Equity-weighted voting system
- Multiple motion types supported:
  - ADD_MEMBER: Onboard new artists
  - REMOVE_MEMBER: Remove artist access
  - FUND_ALLOCATION: Allocate treasury resources
  - POLICY_CHANGE: Modify cooperative policies
  - OTHER: General proposals
- Time-bound voting windows (1008 blocks)
- Prevent duplicate votes

## Contract Constants

```clarity
minimum-artist-count: 3
maximum-single-artist-equity: 40%
motion-voting-period: 1008 blocks
maximum-album-production-time: 52560 blocks
```

## Core Functions

### Public Functions

**Artist Operations**
- `register-artist-member(new-artist, initial-equity-points)` - Register a new artist
- `remove-artist-member(target-artist)` - Deactivate an artist (founder only)

**Album Operations**
- `create-album-project(title, description, budget, royalties, timeline)` - Create new album project
- `fund-album-production(album-id, funding-amount)` - Invest in an album
- `record-album-royalties(album-id, royalty-amount)` - Record royalty earnings
- `distribute-album-royalties(album-id)` - Distribute royalties to investors

**Governance Operations**
- `submit-governance-motion(title, description, type, target, amount)` - Create motion
- `cast-motion-vote(motion-id, vote-in-favor)` - Vote on motions

### Read-Only Functions

- `get-artist-profile(artist-principal)` - Get artist details
- `get-album-details(album-id)` - Get album information
- `get-album-royalty-summary(album-id)` - Get royalty metrics
- `get-artist-investment-details(album-id, artist)` - Get investment data
- `get-motion-details(motion-id)` - Get governance motion details
- `get-cooperative-statistics()` - Get overall cooperative statistics
- `check-artist-voting-eligibility(artist-principal)` - Check voting eligibility
- `calculate-artist-royalty-share(album-id, artist)` - Calculate royalty percentage
- `calculate-total-motion-votes(motion-id)` - Get total votes for motion

## Data Structures

### Maps
- `music-artist-registry` - Artist profiles and equity stakes
- `album-production-registry` - Album project details and status
- `album-royalty-accounts` - Royalty tracking and distribution
- `artist-album-investments` - Individual artist investments
- `cooperative-governance-motions` - Governance proposals
- `artist-vote-history` - Voting participation records

### Variables
- `next-album-id-counter` - Auto-incrementing album ID
- `next-motion-id-counter` - Auto-incrementing motion ID
- `total-active-artists` - Number of active artists
- `total-equity-points-issued` - Total equity points in circulation
- `cooperative-treasury` - Available treasury balance

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u1 | ERR-ACCESS-RESTRICTED | Unauthorized action |
| u2 | ERR-ARTIST-NOT-FOUND | Artist not registered |
| u3 | ERR-ARTIST-ALREADY-REGISTERED | Artist already exists |
| u4 | ERR-INSUFFICIENT-BALANCE | Not enough funds |
| u5 | ERR-INVALID-AMOUNT-VALUE | Invalid amount provided |
| u6 | ERR-ALBUM-NOT-FOUND | Album doesn't exist |
| u7 | ERR-ALBUM-ALREADY-EXISTS | Album already exists |
| u8 | ERR-ALBUM-NOT-IN-PRODUCTION | Wrong album status |
| u9 | ERR-INVALID-EQUITY-PERCENTAGE | Equity share exceeds limit |
| u10 | ERR-PAYOUT-NOT-AVAILABLE | Cannot claim payout |
| u11 | ERR-VOTING-DEADLINE-PASSED | Voting period ended |
| u12 | ERR-DUPLICATE-VOTE | Already voted |
| u13 | ERR-MINIMUM-ARTISTS-REQUIRED | Below minimum threshold |
| u14 | ERR-INVALID-PARAMETER | Parameter validation failed |
| u15 | ERR-STRING-LENGTH-INVALID | String length invalid |

## Security Features

- Founder-only administrative functions
- Permission checks on all state-changing operations
- Overflow/underflow protection on arithmetic operations
- Maximum equity share enforcement (40% cap)
- Minimum artist threshold (3 artists minimum)
- String length validation
- Duplicate prevention mechanisms
- Status verification before operations
- Investment amount validation

## Validation Rules

**String Lengths**
- Album titles: 1-50 characters
- Album descriptions: 1-200 characters
- Motion titles: 1-100 characters
- Motion descriptions: 1-300 characters

**Numeric Constraints**
- Album production timeline: 1 to 52,560 blocks
- Equity points: Must be positive
- Investment amounts: Must be positive
- Maximum individual equity share: 40%
- Royalty amounts: Must be positive

## Usage Examples

### Register an Artist
```clarity
(contract-call? .music-producer-coop register-artist-member 'ST1ARTIST 100)
```

### Create an Album Project
```clarity
(contract-call? .music-producer-coop create-album-project 
  "Summer Vibes EP" 
  "Five-track electronic music project with tropical house influences" 
  u15000 
  u50000 
  u10000)
```

### Fund an Album
```clarity
(contract-call? .music-producer-coop fund-album-production u1 u7500)
```

### Record Royalties
```clarity
(contract-call? .music-producer-coop record-album-royalties u1 u25000)
```

### Distribute Royalties
```clarity
(contract-call? .music-producer-coop distribute-album-royalties u1)
```

### Submit a Governance Motion
```clarity
(contract-call? .music-producer-coop submit-governance-motion 
  "Add New Producer" 
  "Proposal to add DJ Smith who specializes in mixing and mastering" 
  "ADD_MEMBER" 
  (some 'ST1NEWARTIST) 
  none)
```

### Vote on a Motion
```clarity
(contract-call? .music-producer-coop cast-motion-vote u1 true)
```

### Calculate Royalty Share
```clarity
(contract-call? .music-producer-coop calculate-artist-royalty-share u1 'ST1ARTIST)
```

## Workflow Example

1. **Artist Onboarding**: Founder registers artists with initial equity stakes
2. **Album Creation**: An artist creates an album project with budget requirements
3. **Funding Phase**: Multiple artists invest in the album project
4. **Production**: Once fully funded, album status changes to ACTIVE
5. **Royalty Recording**: Lead producer records royalty earnings as they come in
6. **Distribution**: Lead producer distributes royalties proportionally to investors
7. **Governance**: Artists propose and vote on cooperative decisions

## Equity and Royalty Calculation

### Equity Percentage
```
artist_equity_percentage = (artist_equity_points / total_equity_points) * 100
```

### Royalty Share
```
artist_royalty_share = (artist_investment / total_album_funding) * 100
```

Artists receive royalties proportional to their investment in each specific album, independent of their overall equity stake in the cooperative.

## Development

### Prerequisites
- Clarity CLI
- Stacks blockchain node
- Clarinet (for testing)

### Testing
Run comprehensive tests to verify:
- Artist registration and removal flows
- Album project lifecycle (creation, funding, royalty distribution)
- Investment tracking accuracy
- Royalty calculation correctness
- Governance motion proposal and voting
- Edge cases and error handling
- Treasury balance management
- Status transitions

### Deployment
Deploy to Stacks mainnet or testnet using Clarinet or Hiro Wallet.

## Architecture Notes

### Separation of Concerns
- Artist equity stakes determine voting power in governance
- Album investments determine royalty distribution per project
- These two systems operate independently but complement each other

### Treasury Management
The cooperative treasury tracks all funds flowing through the system, including album investments and royalty earnings.