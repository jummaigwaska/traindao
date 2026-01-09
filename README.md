TrainDAO is a decentralized autonomous organization (DAO) that incentivizes open research contributions in AI training through a bounty system. Researchers and contributors can submit training data, models, and research findings to earn rewards while advancing the field of artificial intelligence.

## Overview

TrainDAO creates a marketplace for AI training contributions where:
- **Bounty Creators** can post bounties for specific AI training tasks, datasets, or research problems
- **Contributors** can submit their work (training data, models, research papers) to fulfill bounties
- **Validators** review and approve submissions based on quality criteria
- **Rewards** are distributed automatically through smart contracts

## Core Features

### 1. Bounty Management
- Create bounties with specific requirements and reward amounts
- Set deadlines and validation criteria
- Track bounty status and submissions

### 2. Contribution Submission
- Submit training datasets, model architectures, or research findings
- Include metadata and documentation
- Track submission history and rewards

### 3. Validation System
- Community-driven validation of submissions
- Reputation-based validator selection
- Transparent scoring and approval process

### 4. Reward Distribution
- Automatic STX token distribution for approved submissions
- Bonus rewards for exceptional contributions
- Reputation points system

## Smart Contract Architecture

The TrainDAO system consists of a main contract that handles:
- Bounty creation and management
- Contribution submission and validation
- Reward calculation and distribution
- User reputation tracking
- Community governance features

## Getting Started

### Prerequisites
- Clarinet CLI installed
- STX tokens for bounty creation and gas fees

### Installation

1. Clone the repository
2. Install dependencies:
   ```bash
   npm install
   ```

3. Run contract checks:
   ```bash
   clarinet check
   ```

4. Run tests:
   ```bash
   clarinet test
   ```

## Usage

### Creating a Bounty
```clarity
(contract-call? .traindao create-bounty 
  "Dataset for sentiment analysis" 
  u1000000 
  u144 
  "Requires 10k labeled examples")
```

### Submitting a Contribution
```clarity
(contract-call? .traindao submit-contribution 
  u1 
  "ipfs://QmHashOfDataset" 
  "High-quality sentiment dataset with 15k examples")
```

### Validating Contributions
```clarity
(contract-call? .traindao validate-contribution 
  u1 
  u1 
  u85 
  "Excellent quality dataset, exceeds requirements")
```

## Contract Functions

- `create-bounty`: Create a new AI training bounty
- `submit-contribution`: Submit work for a specific bounty
- `validate-contribution`: Validate and score submitted work
- `claim-reward`: Claim rewards for approved contributions
- `update-reputation`: Update user reputation based on contributions
- `get-bounty-info`: Retrieve bounty details and status
- `get-user-stats`: Get user contribution and reward statistics

## Tokenomics

- Bounty rewards paid in STX tokens
- Validators earn 5% of bounty rewards
- Platform takes 2% fee for maintenance
- Reputation points unlock additional features and higher reward multipliers

## Governance

TrainDAO uses community governance for:
- Platform parameter adjustments
- Validation criteria updates
- New feature proposals
- Dispute resolution

## Contributing

We welcome contributions to improve TrainDAO! Please:
1. Fork the repository
2. Create a feature branch
3. Submit a pull request with clear documentation

## License

This project is licensed under the MIT License.

## Contact

For questions or support, please open an issue in this repository.