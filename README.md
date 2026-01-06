
A decentralized blockchain platform for verified housemaids and service workers, providing transparent background checks and immutable employment history records.

## Overview

The Service Worker Registry leverages blockchain technology to create a trustworthy, tamper-proof system for managing service worker credentials, employment records, and background verification. Employers can verify worker credentials while workers maintain ownership of their employment history.

## Core Features

### Worker Registration
- Onboard service workers with verified identity
- Store essential profile information on-chain
- Track verification status and credentials
- Maintain worker reputation scores

### Background Verification
- Submit and store background check results
- Track verification types (criminal, employment, reference)
- Timestamp all verification activities
- Enable authorized verifiers to update records

### Employment History
- Record employment relationships between workers and employers
- Track start and end dates of employment
- Store performance ratings and feedback
- Build comprehensive work history

### Reputation System
- Calculate reputation scores based on employment history
- Aggregate ratings from multiple employers
- Display total completed assignments
- Provide transparency for hiring decisions

### Access Control
- Contract owner administrative functions
- Authorized verifier management
- Worker profile ownership and updates
- Employer verification rights

## Smart Contract Architecture

The system uses a single Clarity smart contract with the following components:

**Data Structures:**
- Worker profiles with personal and professional details
- Background verification records
- Employment history entries
- Reputation metrics
- Verifier authorization lists

**Public Functions:**
- Worker registration and profile management
- Background check submission and retrieval
- Employment record creation and completion
- Rating submission and reputation queries
- Administrative verifier management

**Read-Only Functions:**
- Profile lookups
- Verification status checks
- Employment history queries
- Reputation score calculations
- Authorization verification

## Usage

### For Service Workers
1. Register profile with personal details
2. Complete background verification through authorized providers
3. Connect with employers and build employment history
4. Maintain updated profile and credentials

### For Employers
1. Search verified worker profiles
2. Review background checks and employment history
3. Check reputation scores and ratings
4. Record employment relationships and submit ratings

### For Verifiers
1. Obtain authorization from contract administrator
2. Conduct thorough background verification
3. Submit verification results on-chain
4. Update verification status as needed

## Security Considerations

- Only authorized verifiers can submit background checks
- Workers control their profile updates
- Employment records require employer signature
- All records are immutable once submitted
- Reputation scores calculated transparently

## Development

Built with Clarinet CLI for Clarity smart contract development.

### Prerequisites
- Clarinet CLI
- Stacks blockchain knowledge
- Understanding of service industry requirements

### Project Structure
```
service-worker-registry/
├── contracts/
│   └── service-registry.clar
├── tests/
│   └── service-registry.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

### Commands
```bash
clarinet check              # Validate contract syntax
clarinet test              # Run test suite
clarinet console           # Interactive REPL
clarinet deploy            # Deploy to network
```

## Future Enhancements

- Multi-language support for global adoption
- Integration with identity verification services
- Mobile application for workers and employers
- Enhanced dispute resolution mechanisms
- Insurance integration for verified workers

## License

MIT License
