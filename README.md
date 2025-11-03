# Ambition-Refactoring-Toolkit

A smart contract system that converts monolithic life goals into maintainable micro-aspirations, helping users break down overwhelming objectives into actionable, testable milestones.

## Overview

The Ambition-Refactoring-Toolkit is a blockchain-based goal management system built on the Stacks blockchain using Clarity smart contracts. It provides a structured approach to decomposing large, complex life goals into smaller, manageable tasks while protecting against scope creep and maintaining focus on core objectives.

## Core Contracts

### 1. Goal Decomposition Pipeline (`goal-decomposition-pipeline.clar`)

The Goal Decomposition Pipeline contract handles the breakdown of monolithic goals into micro-aspirations. It provides:

- **Goal Registration**: Users can register their primary life goals with descriptions and timelines
- **Decomposition Logic**: Automatic splitting of goals into weekly, testable milestones
- **Progress Tracking**: Monitor completion status of individual micro-aspirations
- **Milestone Management**: Create, update, and complete micro-goals systematically
- **Validation**: Ensure goals meet minimum viability criteria before decomposition

**Key Features**:
- Store parent goals with metadata (title, description, deadline, status)
- Generate child micro-aspirations linked to parent goals
- Track completion percentages and progress metrics
- Query goals by owner, status, or timeline
- Support for goal prioritization and weighting

### 2. Scope Creep Sentinel (`scope-creep-sentinel.clar`)

The Scope Creep Sentinel contract protects users from adding unnecessary complexity to their existing goals. It provides:

- **Addition Blocking**: Prevent "and also learn violin" type additions to existing goals
- **Change Proposals**: Structured system for proposing goal modifications
- **Validation Rules**: Configurable rules to determine if additions are scope creep
- **Exception Management**: Allow legitimate goal expansions with proper justification
- **Alert System**: Notify users when scope creep is detected

**Key Features**:
- Define scope boundaries for each goal
- Flag and block unauthorized goal expansions
- Maintain change history and audit trail
- Support for admin override in special cases
- Configurable strictness levels for different goal types

## Architecture

```
User
 │
 ├─→ Goal Decomposition Pipeline
 │    ├─ Register primary goal
 │    ├─ Decompose into micro-aspirations
 │    └─ Track progress
 │
 └─→ Scope Creep Sentinel
      ├─ Monitor goal modifications
      ├─ Block scope creep additions
      └─ Manage change proposals
```

## Smart Contract Design Principles

1. **No Cross-Contract Calls**: Each contract operates independently for maximum reliability
2. **Simple Data Structures**: Uses maps and variables for efficient storage
3. **Clear Ownership**: Each goal is owned by a specific principal
4. **Event Transparency**: Key actions are traceable through return values
5. **Error Handling**: Comprehensive error codes for debugging

## Use Cases

### Personal Development
- Break down "become a software engineer" into weekly learning milestones
- Prevent scope creep like adding "and master data science" mid-journey

### Fitness Goals
- Decompose "get fit" into specific weekly workout and nutrition targets
- Block unrealistic additions like "and run a marathon" without proper training

### Career Advancement
- Split "get promoted" into actionable quarterly objectives
- Guard against overcommitment to unrelated side projects

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testnet/mainnet deployment
- Basic understanding of Clarity smart contract language

### Installation

```bash
# Clone the repository
git clone https://github.com/[username]/Ambition-Refactoring-Toolkit.git
cd Ambition-Refactoring-Toolkit

# Check contracts
clarinet check

# Run tests
clarinet test
```

### Local Development

```bash
# Start a local development environment
clarinet integrate

# Deploy contracts to devnet
clarinet deploy --devnet
```

## Contract Interaction Examples

### Creating a Goal
```clarity
(contract-call? .goal-decomposition-pipeline register-goal 
  "Learn Web Development" 
  "Master HTML, CSS, JavaScript, and React" 
  u52) ;; 52 weeks deadline
```

### Blocking Scope Creep
```clarity
(contract-call? .scope-creep-sentinel validate-addition 
  u1 ;; goal-id
  "and also learn mobile development") ;; proposed addition
```

## Data Structures

### Goal Format
- **ID**: Unique identifier (uint)
- **Owner**: Principal address
- **Title**: String (max 100 chars)
- **Description**: String (max 500 chars)
- **Status**: active | completed | abandoned
- **Created**: Block height timestamp
- **Deadline**: Target completion (in weeks)

### Micro-Aspiration Format
- **ID**: Unique identifier (uint)
- **Parent Goal**: Reference to parent goal ID
- **Title**: Specific milestone description
- **Week Number**: Target completion week
- **Status**: pending | in-progress | completed
- **Priority**: low | medium | high

## Security Considerations

- **Owner Verification**: Only goal owners can modify their goals
- **State Validation**: Contracts validate state transitions
- **No External Dependencies**: Self-contained logic reduces attack surface
- **Immutable History**: All changes are permanently recorded on-chain

## Testing

Run the test suite:
```bash
clarinet test
```

Tests cover:
- Goal registration and decomposition
- Scope creep detection and blocking
- Edge cases and error conditions
- Access control and permissions

## Roadmap

- [ ] Add goal templates for common use cases
- [ ] Implement goal sharing and accountability partners
- [ ] Create analytics dashboard for progress visualization
- [ ] Add reward mechanisms for milestone completion
- [ ] Support for goal dependencies and prerequisites

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

MIT License - see LICENSE file for details

## Contact

For questions or support, please open an issue on GitHub.

---

**Built with Clarity on Stacks**
