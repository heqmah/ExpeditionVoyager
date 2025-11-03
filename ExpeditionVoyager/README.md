# ExpeditionVoyager 

A decentralized adventure expedition management platform built on the Stacks blockchain. Coordinate multi-destination journeys, manage explorer teams, and document discoveries with transparent governance.

## Overview

ExpeditionVoyager enables expedition leaders to organize complex adventures while explorers collaborate on discoveries and earn rewards. The platform uses blockchain technology to ensure transparent supply allocation, fair bounty distribution, and democratic journey endorsements.

## Key Features

- **Multi-Journey Management**: Plan and execute multiple expeditions simultaneously
- **Explorer Governance**: Democratic voting system for journey completion
- **Discovery Tracking**: Log and reward individual findings
- **Honor System**: Reputation-based explorer ranking
- **Supply Management**: Transparent resource allocation and provisioning
- **Milestone-Based Rewards**: Automatic bounty distribution upon discovery completion

## Core Concepts

### Journeys
Expeditions are organized into journeys with distinct phases:
- **Preparing** (State 0): Planning and resource allocation
- **Exploring** (State 1): Active discovery phase
- **Documenting** (State 2): Review and endorsement period
- **Archived** (State 3): Successfully completed
- **Abandoned** (State 4): Cancelled by leader

### Discoveries
Individual findings within a journey:
- Assigned to specific explorers
- Include bounties for completion
- Tracked with detailed notes
- Contribute to explorer honor points

### Explorers
Registered participants with specialties:
- Unique expertise tags
- Honor point reputation system
- Voting rights on journey completion
- Reward balance tracking

## Smart Contract Functions

### Admin Functions (Expedition Leader Only)

**recruit-explorer**
```clarity
(recruit-explorer 'SP123... "Cartographer")
```
Register a new explorer with their specialty.

**chart-journey**
```clarity
(chart-journey 
  "Mount Everest Summit" 
  "Northern route via Tibet..." 
  u5000000 
  u1000 
  'SP123... 
  u3)
```
Create a new expedition journey with supply allocation.

**halt-expedition / resume-expedition**
```clarity
(halt-expedition)
(resume-expedition)
```
Emergency controls for the entire expedition system.

### Navigator Functions

**update-journey-state**
```clarity
(update-journey-state u1 u1)
```
Transition a journey through its lifecycle states.

**log-discovery**
```clarity
(log-discovery u1 "Ancient ruins discovered..." 'SP123... u100000)
```
Record a new discovery with assigned explorer and bounty.

### Explorer Functions

**complete-discovery**
```clarity
(complete-discovery u1)
```
Mark assigned discovery as completed to claim bounty.

**endorse-journey**
```clarity
(endorse-journey u1)
```
Vote to approve journey completion (during documenting state).

**claim-rewards**
```clarity
(claim-rewards)
```
Withdraw accumulated discovery bounties.

### Financial Functions

**provision-supplies**
```clarity
(provision-supplies u1000000)
```
Deposit STX to fund expedition supplies.

## Read-Only Functions

- `get-journey`: Retrieve journey details
- `get-discovery`: View discovery information
- `get-explorer`: Check explorer profile and honor points
- `get-reward-balance`: View accumulated bounties
- `get-journey-endorsement`: Check if explorer endorsed journey
- `get-expedition-info`: Overall expedition statistics
- `is-expedition-halted`: Check system status

## Journey Lifecycle

```
PREPARING → (navigator initiates) → EXPLORING
    ↓
(discoveries logged and completed)
    ↓
EXPLORING → (navigator completes) → DOCUMENTING
    ↓
(explorers endorse journey)
    ↓
DOCUMENTING → (sufficient votes) → ARCHIVED
```

## Honor System

Explorers earn honor points through:
- **Completing Discoveries**: +10 honor per discovery
- **Endorsing Journeys**: +10 honor per endorsement

Honor points build explorer reputation within the expedition community.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-leader-only | Action restricted to expedition leader |
| u101 | err-not-found | Requested resource doesn't exist |
| u102 | err-unauthorized | Insufficient permissions |
| u103 | err-invalid-input | Invalid parameter provided |
| u104 | err-insufficient-supplies | Not enough available supplies |
| u105 | err-already-exists | Resource already registered |
| u106 | err-invalid-state | Invalid state transition |
| u107 | err-journey-not-active | Journey not in exploring state |
| u108 | err-discovery-completed | Discovery already marked complete |
| u109 | err-insufficient-votes | Not enough endorsements |
| u110 | err-expedition-halted | System is paused |

## Use Cases

### 1. Mountain Climbing Expeditions
- Track summit attempts
- Log equipment usage
- Reward successful climbers

### 2. Archaeological Digs
- Manage excavation sites
- Document artifact discoveries
- Coordinate specialist teams

### 3. Marine Exploration
- Plan deep-sea dives
- Record new species findings
- Allocate research vessel resources

### 4. Space Missions
- Coordinate satellite deployments
- Log scientific observations
- Manage crew assignments

### 5. Wildlife Conservation
- Track endangered species
- Document habitat surveys
- Reward field researchers

## Security Features

- **Role-Based Access Control**: Leader, navigator, and explorer permissions
- **Democratic Governance**: 60% minimum endorsement threshold
- **Emergency Halt**: Leader can pause all operations
- **Transparent Accounting**: All supplies and rewards on-chain
- **Immutable Records**: Discovery logs permanently recorded

## Constants & Configuration

```clarity
min-vote-percentage: 60%
explorer-honor: 10 points
max-description-length: 256 characters
```

## Example Workflow

1. **Setup Phase**
   ```clarity
   ;; Leader recruits explorers
   (recruit-explorer 'SP1... "Geologist")
   (recruit-explorer 'SP2... "Biologist")
   
   ;; Provision supplies
   (provision-supplies u10000000)
   ```

2. **Journey Planning**
   ```clarity
   ;; Chart new journey
   (chart-journey 
     "Amazon Rainforest" 
     "Northern sector exploration..." 
     u5000000 
     u1005 
     'SP1... 
     u2)
   ```

3. **Exploration**
   ```clarity
   ;; Navigator starts journey
   (update-journey-state u1 u1)
   
   ;; Log discoveries
   (log-discovery u1 "New orchid species..." 'SP2... u50000)
   
   ;; Explorers complete work
   (complete-discovery u1)
   ```

4. **Documentation**
   ```clarity
   ;; Navigator moves to documenting
   (update-journey-state u1 u2)
   
   ;; Explorers endorse
   (endorse-journey u1)
   
   ;; Archive when endorsed
   (update-journey-state u1 u3)
   ```

5. **Rewards**
   ```clarity
   ;; Explorers claim bounties
   (claim-rewards)
   ```

## Future Enhancements

- NFT certificates for major discoveries
- Multi-sig navigator controls
- DAO governance for expedition decisions
- Integration with geolocation oracles
- Expedition insurance pools
- Cross-chain explorer profiles
