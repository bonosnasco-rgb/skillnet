
## Overview

SkillNet is a blockchain-based skill verification system that allows users to create, manage, and verify professional skills on-chain. The platform enables individuals to build a verifiable skill portfolio that can be trusted and referenced by employers, collaborators, and the broader professional community.

## Features

### Core Functionality

- **Skill Registration**: Users can register new skills with detailed metadata including skill name, category, proficiency level, and supporting evidence
- **Skill Verification**: Third-party verifiers can endorse skills, adding credibility to user profiles
- **Skill Portfolio Management**: Users can update skill proficiency, deactivate outdated skills, and manage their entire skill portfolio
- **Verification System**: Built-in endorsement mechanism allowing qualified verifiers to validate user skills
- **Skill Discovery**: Query skills by user, category, or verification status

### Key Components

1. **User Profiles**: On-chain identity for skill holders
2. **Skill Records**: Immutable records of registered skills with metadata
3. **Verification System**: Endorsement mechanism for skill validation
4. **Category Management**: Organized skill taxonomy
5. **Search & Query**: Find skills by multiple criteria

## Smart Contract Architecture

The system is built on a single, comprehensive Clarity smart contract that handles:

- User registration and profile management
- Skill creation and updates
- Verification and endorsement workflow
- Access control and permissions
- Data queries and reporting

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd skillnet

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Usage

#### Register a User Profile
```clarity
(contract-call? .skillnet register-user "Alice Developer" "Full-stack developer specializing in blockchain")
```

#### Add a Skill
```clarity
(contract-call? .skillnet add-skill 
  "Solidity Programming" 
  "blockchain" 
  u85 
  "https://certificate.example.com/solidity")
```

#### Verify a Skill
```clarity
(contract-call? .skillnet verify-skill u1 "Verified proficiency in Solidity")
```

#### Query User Skills
```clarity
(contract-call? .skillnet get-user-skills tx-sender)
```

## Data Models

### User Profile
- Principal (wallet address)
- Display name
- Bio/description
- Registration timestamp
- Total skills count

### Skill Record
- Unique skill ID
- Owner principal
- Skill name
- Category
- Proficiency level (0-100)
- Evidence URL
- Verification status
- Verifier principal (if verified)
- Timestamps

### Verification
- Skill ID reference
- Verifier principal
- Verification comment
- Verification timestamp

## Security Features

- Owner-only skill updates
- Authorized verifier system
- Immutable verification records
- Principal-based access control

## Development

### Project Structure
```
skillnet/
├── contracts/
│   └── skillnet.clar       # Main smart contract
├── tests/
│   └── skillnet_test.ts    # Contract tests
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

### Testing

Run the test suite:
```bash
clarinet test
```

### Deployment

1. Configure your deployment settings in `settings/Mainnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deploy --network mainnet
```

## Use Cases

- **Job Seekers**: Build a verifiable skill portfolio
- **Employers**: Verify candidate skills with on-chain endorsements
- **Educators**: Issue skill certificates that are blockchain-verified
- **Freelancers**: Showcase verified abilities to potential clients
- **Professional Networks**: Create trusted skill-based communities

## Roadmap

- [ ] NFT-based skill badges
- [ ] Skill expiration and renewal system
- [ ] Integration with educational platforms
- [ ] Reputation scoring algorithm
- [ ] Mobile wallet integration

## Contributing

Contributions are welcome! Please follow standard GitHub workflow:

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## License

MIT License - see LICENSE file for details

## Contact

For questions and support, please open an issue on GitHub.

---

**Built with Clarity on Stacks** 🔗
