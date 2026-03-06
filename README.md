
## Overview

The Contractor Reputation Ledger provides a trustless mechanism for tracking contractor performance across multiple projects. Every interaction—from project registration to completion verification—is recorded permanently on-chain, creating an auditable history that helps future clients make informed hiring decisions.

## Core Features

### Contractor Registration
- Contractors register their profiles with contact information and specializations
- Each contractor receives a unique on-chain identity
- Profile information can be updated by the contractor

### Project Management
- Clients create project records with scope, budget, and timeline
- Projects are linked to specific contractors
- Status tracking from initiation through completion

### Verification System
- Clients verify project completion and quality
- Multiple verification types: on-time delivery, budget adherence, quality standards
- Immutable completion records prevent tampering

### Reputation Scoring
- Automated score calculation based on verified completions
- Weighted metrics for different performance aspects
- Public visibility of all contractor scores

### Dispute Resolution
- Clients can flag projects for disputes
- Dispute records are maintained on-chain
- Resolution status tracking

### Performance Analytics
- Total projects completed per contractor
- Success rates and average scores
- Time-based performance trends

## Technical Architecture

Built entirely in Clarity for the Stacks blockchain, this contract uses:
- Map-based data structures for efficient lookups
- Principal-based authentication for security
- Uint counters for generating unique identifiers
- Comprehensive error handling

## Use Cases

- **Clients**: Research contractor history before hiring
- **Contractors**: Build verifiable reputation over time
- **Industry Analysis**: Aggregate performance data for market insights
- **Quality Assurance**: Track and improve service standards

## Data Structures

### Contractors
Each contractor profile stores:
- Owner principal
- Registration timestamp
- Contact information
- Specialization area
- Active status
- Performance metrics

### Projects
Project records include:
- Unique identifier
- Contractor principal
- Client principal
- Financial details
- Timeline information
- Verification status
- Quality ratings

### Reputation Scores
Score tracking contains:
- Completion rates
- Quality averages
- Timeliness metrics
- Overall reputation score

## Security Considerations

- Only authorized parties can modify their own data
- Clients cannot alter contractor profiles
- Verification requires client signature
- All state changes are auditable

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet new contractor-reputation-ledger
cd contractor-reputation-ledger
```

### Testing

```bash
clarinet check
clarinet test
```

## Contract Functions

### Public Functions
- `register-contractor`: Create contractor profile
- `update-contractor-info`: Modify profile details
- `create-project`: Initialize new project
- `verify-completion`: Mark project as complete
- `submit-rating`: Add quality rating
- `flag-dispute`: Report project issues
- `resolve-dispute`: Update dispute status

### Read-Only Functions
- `get-contractor-info`: Retrieve profile data
- `get-contractor-score`: View reputation metrics
- `get-project-details`: Access project information
- `get-contractor-projects`: List all projects for a contractor
- `calculate-reputation`: Compute current score
- `get-total-contractors`: Count registered contractors
- `get-total-projects`: Count all projects

## Future Enhancements

- Multi-signature verification for large projects
- Time-locked payment escrow integration
- Skill-specific reputation tracking
- Peer review mechanisms
- Contractor certification badges

## License

MIT

## Contributing

Contributions welcome. Please ensure all code passes `clarinet check` before submitting.
