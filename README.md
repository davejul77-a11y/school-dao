## Overview

SchoolDAO is a blockchain-based governance system designed specifically for schools, enabling transparent and democratic decision-making through parent and teacher voting. This system leverages the Stacks blockchain and Clarity smart contracts to create a secure, transparent, and immutable voting platform for school-related decisions.

## Features

### Core Functionality
- **Member Registration**: Parents and teachers can register as voting members
- **Proposal Creation**: Any member can create proposals for school governance
- **Democratic Voting**: Secure voting system with proposal support/opposition
- **Role-Based Access**: Different voting rights for parents vs teachers
- **Transparent Results**: All voting results are publicly auditable on the blockchain
- **Time-Limited Voting**: Proposals have voting periods with automatic closure

### Voting System
- **Proposal Lifecycle**: Created → Active → Closed → Executed/Rejected
- **Voting Power**: Equal voting rights for all registered members
- **Quorum Requirements**: Minimum participation thresholds for valid votes
- **Anti-Manipulation**: One vote per member per proposal

## Smart Contract Architecture

The system consists of a single main contract:

### `school-dao.clar`
- Member management (registration, role assignment)
- Proposal creation and management
- Voting mechanism implementation
- Result calculation and proposal execution

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd school-dao
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

### Development

#### Running Tests
```bash
clarinet test
```

#### Local Development
```bash
clarinet console
```

### Deployment

1. Configure your deployment settings in `settings/` directory
2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

## Usage Examples

### Register as a Member
```clarity
(contract-call? .school-dao register-member "parent")
```

### Create a Proposal
```clarity
(contract-call? .school-dao create-proposal 
  "Implement new lunch program" 
  "Proposal to introduce healthier lunch options" 
  u144) ;; 144 blocks (~24 hours)
```

### Vote on a Proposal
```clarity
(contract-call? .school-dao vote u1 true) ;; Vote yes on proposal 1
```

### Check Proposal Status
```clarity
(contract-call? .school-dao get-proposal u1)
```

## Governance Model

### Member Types
- **Parents**: Community stakeholders with voting rights
- **Teachers**: Educational professionals with voting rights
- **Admins**: System administrators (contract deployer)

### Proposal Categories
- Budget allocations
- Policy changes
- Educational programs
- Infrastructure improvements
- Staffing decisions
- Event planning

### Voting Rules
- Simple majority required for proposal passage
- Minimum 30% member participation (quorum)
- Voting period: 24-72 hours (configurable)
- No vote changing once submitted

## Security Features

- **Access Control**: Role-based permissions
- **Vote Integrity**: One vote per member per proposal
- **Immutable Records**: All votes permanently recorded on blockchain
- **Transparent Process**: Public visibility of all proposals and results

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest with Clarinet SDK

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make changes and add tests
4. Run `clarinet check` and `clarinet test`
5. Submit a pull request

## License

This project is open source and available under the MIT License.

## Support

For questions, issues, or contributions, please:
- Open an issue on GitHub
- Join our community discussions
- Review the documentation

## Roadmap

### Phase 1 (Current)
- ✅ Basic voting system
- ✅ Member registration
- ✅ Proposal management

### Phase 2 (Future)
- 🔄 Advanced voting mechanisms (ranked choice, weighted)
- 🔄 Multi-signature proposals
- 🔄 Integration with school management systems

### Phase 3 (Future)
- 🔄 Mobile application
- 🔄 Notification system
- 🔄 Analytics dashboard

---

Built with ❤️ for transparent school governance