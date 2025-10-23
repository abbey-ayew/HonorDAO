# HonorDAO

A decentralized achievement recognition protocol with merit-based voting built on the Stacks blockchain using Clarity smart contracts.

## Overview

HonorDAO is a community-driven protocol that enables users to create, validate, and recognize achievements through a reputation-based voting system. The protocol incentivizes quality contributions by rewarding both achievement creators and recipients with reputation points that increase their voting power within the ecosystem.

## Features

- **Decentralized Achievement Creation**: Users with sufficient reputation can create achievement proposals for community members
- **Merit-Based Voting System**: Voting power scales with user reputation, ensuring experienced community members have proportional influence
- **Automated Verification**: Achievements are automatically verified when they meet minimum vote thresholds and community consensus
- **Reputation Economy**: Users earn reputation through verified achievements and successful proposals, creating a sustainable incentive structure
- **Time-Bound Voting**: Each achievement has a 24-hour voting window (144 blocks) to ensure timely decision-making
- **Achievement Collections**: Users can claim verified achievements, building their on-chain achievement portfolio

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3.0
- **Contract Version**: 1.0.0
- **Voting Duration**: 144 blocks (~24 hours)
- **Minimum Reputation to Create**: 10 points
- **Minimum Votes to Verify**: 3 votes
- **Initial User Reputation**: 5 points

### Reputation Tiers and Voting Power

| Reputation Range | Voting Power |
|-----------------|--------------|
| 1-10            | 1            |
| 11-50           | 2            |
| 51-100          | 3            |
| 100+            | 5            |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development environment
- Node.js (v18 or higher)
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd HonorDAO
```

2. Navigate to the contract directory:
```bash
cd HonorDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet --version
```

## Usage Examples

### Initialize a New User

Before participating in HonorDAO, users must initialize their account to receive starting reputation:

```clarity
(contract-call? .HonorDAO initialize-user)
```

Returns: `(ok true)` on success, `(err u102)` if already initialized

### Create an Achievement

Users with reputation >= 10 can create achievements for community members:

```clarity
(contract-call? .HonorDAO create-achievement
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
  "First Contribution"                            ;; title
  u"Successfully merged first pull request to the project repository"  ;; description
  "Development"                                    ;; category
)
```

Returns: `(ok uint)` with the achievement ID

### Vote on an Achievement

Cast a weighted vote on an active achievement proposal:

```clarity
(contract-call? .HonorDAO vote-on-achievement
  u0     ;; achievement-id
  true   ;; vote-for (true = support, false = oppose)
)
```

Returns: `(ok true)` on success

### Claim a Verified Achievement

Recipients can claim achievements once verified by the community:

```clarity
(contract-call? .HonorDAO claim-achievement u0)
```

Returns: `(ok true)` on success

This action:
- Adds the achievement to the user's collection
- Increases recipient reputation by 1
- Rewards the creator with 2 reputation points

### Query Functions

Check user reputation:
```clarity
(contract-call? .HonorDAO get-user-reputation 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Get achievement details:
```clarity
(contract-call? .HonorDAO get-achievement u0)
```

Check if achievement is verified:
```clarity
(contract-call? .HonorDAO is-achievement-verified u0)
```

View user's voting power:
```clarity
(contract-call? .HonorDAO get-voting-power 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions Documentation

### Public Functions

#### `initialize-user`
Initializes a new user in the system with starting reputation.

**Parameters**: None

**Returns**: `(response bool uint)`

**Effects**:
- Sets user reputation to 5
- Sets initial voting power to 1
- Can only be called once per principal

#### `create-achievement`
Creates a new achievement proposal for a recipient.

**Parameters**:
- `recipient` (principal): The address of the achievement recipient
- `title` (string-ascii 100): Achievement title
- `description` (string-utf8 500): Detailed description
- `category` (string-ascii 50): Achievement category

**Returns**: `(response uint uint)` - Achievement ID on success

**Requirements**:
- Caller must have reputation >= 10

#### `vote-on-achievement`
Cast a reputation-weighted vote on an achievement.

**Parameters**:
- `achievement-id` (uint): ID of the achievement to vote on
- `vote-for` (bool): true to support, false to oppose

**Returns**: `(response bool uint)`

**Requirements**:
- Achievement must exist
- Voting period must be active
- Caller must not have already voted
- Caller must have reputation >= 1

**Effects**:
- Records vote with weight based on voter reputation
- May automatically verify achievement if thresholds are met

#### `claim-achievement`
Allows a recipient to claim a verified achievement.

**Parameters**:
- `achievement-id` (uint): ID of the achievement to claim

**Returns**: `(response bool uint)`

**Requirements**:
- Caller must be the achievement recipient
- Achievement must be verified

**Effects**:
- Adds achievement to recipient's collection
- Increases recipient reputation by 1
- Increases creator reputation by 2
- Updates voting power for both parties

### Read-Only Functions

#### `get-achievement`
Retrieves achievement details.

**Parameters**: `achievement-id` (uint)

**Returns**: `(response (optional {...}) uint)`

#### `get-user-reputation`
Gets the reputation score for a user.

**Parameters**: `user` (principal)

**Returns**: `(response uint uint)`

#### `get-voting-power`
Gets the current voting power for a user.

**Parameters**: `user` (principal)

**Returns**: `(response uint uint)`

#### `has-achievement`
Checks if a user has claimed a specific achievement.

**Parameters**:
- `user` (principal)
- `achievement-id` (uint)

**Returns**: `(response bool uint)`

#### `get-vote`
Retrieves vote details for a specific voter on an achievement.

**Parameters**:
- `achievement-id` (uint)
- `voter` (principal)

**Returns**: `(response (optional {vote: bool, weight: uint}) uint)`

#### `get-achievement-count`
Returns the total number of achievements created.

**Parameters**: None

**Returns**: `(response uint uint)`

#### `is-achievement-verified`
Checks if an achievement has been verified.

**Parameters**: `achievement-id` (uint)

**Returns**: `(response bool uint)`

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
cd HonorDAO_contract
clarinet console
```

2. Deploy the contract in the console:
```clarity
(contract-call? .HonorDAO initialize-user)
```

### Testing

Run the test suite:
```bash
npm test
```

Run tests with coverage report:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Thoroughly test on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

**Warning**: Mainnet deployments are irreversible. Ensure comprehensive testing is complete.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Achievement or resource not found |
| u102 | err-already-exists | User already initialized or resource exists |
| u103 | err-unauthorized | Caller not authorized for this action |
| u104 | err-invalid-vote | Invalid vote parameters |
| u105 | err-already-voted | User already voted on this achievement |
| u106 | err-voting-closed | Voting period has ended |
| u107 | err-insufficient-reputation | User lacks required reputation |
| u108 | err-achievement-not-verified | Achievement not yet verified by community |

## Security Notes

### Audit Status
This contract has not undergone a formal security audit. Use at your own risk.

### Security Considerations

1. **Vote Weight Calculation**: Voting power is derived from reputation using a tiered system. The calculation is deterministic and cannot be manipulated.

2. **Reputation Integrity**: Reputation can only be increased through legitimate achievement claims. There is no mechanism to decrease reputation, which may be addressed in future versions.

3. **Voting Period**: The 144-block voting window is hardcoded and cannot be changed post-deployment. Plan achievement proposals accordingly.

4. **Single Vote Per User**: The contract prevents double-voting through the `achievement-votes` map. Each principal can vote only once per achievement.

5. **Automatic Verification**: Achievements are automatically verified when votes-for >= 3 and votes-for > votes-against. This happens during the voting process, not at a specific end time.

6. **Claim Restrictions**: Only the designated recipient can claim an achievement, preventing unauthorized claims.

7. **Initialization**: User initialization can only occur once per principal. Initial reputation is fixed at 5 points.

### Best Practices

- Initialize your account before attempting to create achievements
- Build reputation gradually before creating achievement proposals
- Review achievement details carefully before voting
- Ensure achievement descriptions are clear and verifiable
- Participate in voting to build reputation and influence
- Claim verified achievements promptly to receive reputation rewards

### Known Limitations

- No mechanism to revoke or dispute verified achievements
- Reputation can only increase, never decrease
- No governance mechanism to update contract parameters
- Achievement data is immutable once created
- Voting period cannot be extended for individual achievements

## Contributing

Contributions are welcome. Please ensure:
- All tests pass before submitting pull requests
- New features include corresponding test coverage
- Code follows existing Clarity best practices
- Documentation is updated for any interface changes

## License

This project is provided as-is for educational and development purposes. Review and audit thoroughly before production use.

## Resources

- [Clarity Language Reference](https://docs.stacks.co/clarity/language-overview)
- [Stacks Blockchain Documentation](https://docs.stacks.co/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [Hiro Platform](https://www.hiro.so/)

## Support

For questions, issues, or contributions, please open an issue in the repository.