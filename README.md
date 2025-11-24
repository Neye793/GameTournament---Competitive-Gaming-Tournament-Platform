# GameTournament - Competitive Gaming Tournament Platform

A decentralized esports tournament management system built on the Stacks blockchain, featuring automated prize distribution, ELO-based ranking, match tracking, and transparent tournament organization.

## Overview

GameTournament revolutionizes competitive gaming by providing a transparent, blockchain-based platform for organizing and participating in esports tournaments. The smart contract handles tournament creation, player registration, match tracking, prize distribution, and comprehensive player statistics with verifiable on-chain records.

## Key Features

### For Tournament Organizers
- **Tournament Creation**: Launch competitive gaming events with customizable parameters
- **Entry Fee Management**: Set participation costs that build prize pools automatically
- **Match Scheduling**: Define tournament duration and timing
- **Prize Distribution**: Control when and how prizes are distributed
- **Tournament Control**: Start, cancel, or complete tournaments as needed
- **Multi-game Support**: Organize tournaments across different game types

### For Players
- **Easy Registration**: Join tournaments with transparent entry fees
- **Match Tracking**: View detailed match history and results
- **Prize Claims**: Claim winnings from completed tournaments
- **ELO Rating System**: Dynamic skill rating based on performance
- **Statistics Dashboard**: Track wins, earnings, and win rates
- **Leaderboard Rankings**: Compete for top positions per game type

### Platform Features
- **Automated Prize Pools**: Entry fees automatically accumulate
- **Match Result Recording**: Immutable match outcome storage
- **ELO System**: Dynamic player rating adjustments (+25 win, -15 loss)
- **Multi-game Leaderboards**: Separate rankings per game type
- **Tournament States**: Registration, Active, Completed, Cancelled
- **Transparent Statistics**: Public visibility of all tournament data

## Tournament Lifecycle

```
1. Creation (registration)
   ↓
2. Player Registration
   ↓
3. Start Tournament (active)
   ↓
4. Match Play & Results
   ↓
5. Tournament End
   ↓
6. Prize Distribution (completed)
   ↓
7. Prize Claims
```

## Smart Contract Functions

### Public Functions

#### Tournament Management

**create-tournament**
```clarity
(create-tournament (name (string-ascii 128)) 
                   (game-type (string-ascii 64)) 
                   (max-players uint) 
                   (entry-fee uint) 
                   (start-block uint) 
                   (duration-blocks uint))
```
Creates a new tournament with specified parameters.
- Parameters: Tournament name, game type, player limit, entry cost, start time, duration
- Returns: Unique tournament ID
- Initial Status: "registration"
- Validation: max-players > 1, start-block > current block

**register-for-tournament**
```clarity
(register-for-tournament (tournament-id uint))
```
Registers a player for a specific tournament.
- Fee: Entry fee amount added to prize pool
- Status Required: "registration"
- Restrictions: One registration per player per tournament
- Updates: Prize pool automatically incremented

**start-tournament**
```clarity
(start-tournament (tournament-id uint))
```
Activates a tournament and begins competition.
- Authorization: Tournament organizer only
- Timing: Must be at or after scheduled start block
- Status Change: "registration" → "active"
- Prerequisites: Must be in registration status

**submit-match-result**
```clarity
(submit-match-result (match-id uint) (score1 uint) (score2 uint))
```
Records the outcome of a tournament match.
- Updates: Winner determination, scores, completion status
- ELO Adjustments: +25 for winner, -15 for loser
- Immutable: Once completed, match cannot be changed
- Timestamp: Records block height of match completion

**distribute-prizes**
```clarity
(distribute-prizes (tournament-id uint))
```
Marks tournament as complete and enables prize claiming.
- Authorization: Tournament organizer only
- Timing: Must be at or after tournament end block
- Status Change: "active" → "completed"
- Effect: Enables prize claiming for participants

**claim-prize**
```clarity
(claim-prize (tournament-id uint))
```
Allows players to claim tournament winnings based on final rank.
- Requirements: Tournament must be "completed"
- Amount: Based on final rank and prize distribution
- Updates: Player total earnings statistics
- Restriction: Must have a final rank assigned

**cancel-tournament**
```clarity
(cancel-tournament (tournament-id uint))
```
Cancels a tournament before it starts.
- Authorization: Tournament organizer only
- Status Required: "registration" (not yet started)
- Status Change: → "cancelled"
- Effect: Tournament cannot be started or resumed

### Read-Only Functions

**get-tournament**
```clarity
(get-tournament (tournament-id uint))
```
Retrieves complete tournament information and current status.

**get-match**
```clarity
(get-match (match-id uint))
```
Returns detailed match information including scores and winner.

**get-player-stats**
```clarity
(get-player-stats (player principal))
```
Retrieves comprehensive player statistics across all tournaments.

**get-leaderboard-entry**
```clarity
(get-leaderboard-entry (game-type (string-ascii 64)) (player principal))
```
Returns player's ranking and statistics for a specific game type.

**get-platform-stats**
```clarity
(get-platform-stats)
```
Returns global platform statistics including total prize pool and tournament count.

## Data Structures

### Tournament
```clarity
{
  organizer: principal,
  name: (string-ascii 128),
  game-type: (string-ascii 64),
  max-players: uint,
  entry-fee: uint,
  prize-pool: uint,
  start-block: uint,
  end-block: uint,
  status: (string-ascii 16),
  winner: (optional principal),
  created-at: uint
}
```

**Status Values**: "registration", "active", "completed", "cancelled"

### Tournament Participant
```clarity
{
  registered-at: uint,
  seed: uint,
  eliminated: bool,
  final-rank: (optional uint)
}
```
Keyed by: `{tournament-id: uint, player: principal}`

### Match
```clarity
{
  tournament-id: uint,
  round: uint,
  player1: principal,
  player2: principal,
  winner: (optional principal),
  score1: uint,
  score2: uint,
  completed: bool,
  played-at: (optional uint)
}
```

### Player Statistics
```clarity
{
  tournaments-played: uint,
  tournaments-won: uint,
  total-earnings: uint,
  win-rate: uint,
  current-elo: uint
}
```

**Default ELO**: 1000 (for new players)

### Leaderboard Entry
```clarity
{
  points: uint,
  wins: uint,
  losses: uint,
  rank: uint
}
```
Keyed by: `{game-type: (string-ascii 64), player: principal}`

### Prize Distribution
```clarity
uint (prize amount)
```
Keyed by: `{tournament-id: uint, rank: uint}`

## ELO Rating System

### Calculation Rules
- **Starting ELO**: 1000 (default for new players)
- **Win Adjustment**: +25 points
- **Loss Adjustment**: -15 points
- **Update Timing**: After each completed match

### Example Progression
```
Player A (ELO 1000) vs Player B (ELO 1000)
Player A wins:
  - Player A: 1000 + 25 = 1025
  - Player B: 1000 - 15 = 985

Player A (ELO 1025) vs Player C (ELO 1050)
Player A loses:
  - Player A: 1025 - 15 = 1010
  - Player C: 1050 + 25 = 1075
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Tournament, match, or player not found |
| u102 | err-unauthorized | Caller not authorized (not organizer) |
| u103 | err-tournament-full | Maximum players reached |
| u104 | err-tournament-started | Tournament already started or wrong status |
| u105 | err-invalid-score | Invalid parameter (e.g., max-players ≤ 1) |
| u106 | err-already-registered | Player already registered for tournament |

## Usage Examples

### Creating a Tournament
```clarity
;; Create a 16-player tournament with 10 STX entry fee
(contract-call? .game-tournament create-tournament 
  "Spring Championship 2024" 
  "Fortnite" 
  u16 
  u10000000 
  u1000 
  u144)
;; Returns: (ok u1)
```

### Registering for Tournament
```clarity
;; Join tournament #1
(contract-call? .game-tournament register-for-tournament u1)
;; Returns: (ok true)
;; Prize pool increases by entry fee
```

### Starting Tournament
```clarity
;; Organizer starts the tournament (at or after start-block)
(contract-call? .game-tournament start-tournament u1)
;; Returns: (ok true)
;; Status changes to "active"
```

### Submitting Match Results
```clarity
;; Record match result: Player 1 scored 25, Player 2 scored 18
(contract-call? .game-tournament submit-match-result 
  u1 
  u25 
  u18)
;; Returns: (ok <winner-principal>)
;; Updates ELO ratings for both players
```

### Distributing Prizes
```clarity
;; Organizer marks tournament complete (at or after end-block)
(contract-call? .game-tournament distribute-prizes u1)
;; Returns: (ok true)
;; Enables prize claiming
```

### Claiming Prize
```clarity
;; Player claims their prize based on final rank
(contract-call? .game-tournament claim-prize u1)
;; Returns: (ok <prize-amount>)
;; Updates player's total earnings
```

### Querying Statistics
```clarity
;; Get tournament information
(contract-call? .game-tournament get-tournament u1)

;; Get player statistics
(contract-call? .game-tournament get-player-stats 'SP2PLAYER...)

;; Get leaderboard entry
(contract-call? .game-tournament get-leaderboard-entry "Fortnite" 'SP2PLAYER...)

;; Get platform stats
(contract-call? .game-tournament get-platform-stats)
```

## Prize Distribution Setup

### Manual Configuration
Organizers must set prize distributions before distributing prizes:

```clarity
;; Example: 60% / 30% / 10% split for top 3
;; Total prize pool: 160 STX (16 players × 10 STX)

;; 1st place: 96 STX (60%)
(map-set prize-distributions {tournament-id: u1, rank: u1} u96000000)

;; 2nd place: 48 STX (30%)
(map-set prize-distributions {tournament-id: u1, rank: u2} u48000000)

;; 3rd place: 16 STX (10%)
(map-set prize-distributions {tournament-id: u1, rank: u3} u16000000)
```

### Common Prize Structures

**Winner Takes All**
- 1st: 100%

**Top 3 Split**
- 1st: 60%
- 2nd: 30%
- 3rd: 10%

**Top 4 Split**
- 1st: 50%
- 2nd: 30%
- 3rd: 15%
- 4th: 5%

**Top 8 Split (Gradual)**
- 1st: 35%
- 2nd: 25%
- 3rd: 15%
- 4th: 10%
- 5th-8th: 3.75% each

## Integration Guide

### Frontend Integration

**Tournament Creation Flow**
```javascript
import { openContractCall, uintCV, stringAsciiCV } from '@stacks/connect';

async function createTournament(name, gameType, maxPlayers, entryFee, startBlock, duration) {
  const functionArgs = [
    stringAsciiCV(name),
    stringAsciiCV(gameType),
    uintCV(maxPlayers),
    uintCV(entryFee),
    uintCV(startBlock),
    uintCV(duration)
  ];
  
  return await openContractCall({
    contractAddress: 'SP2...',
    contractName: 'game-tournament',
    functionName: 'create-tournament',
    functionArgs,
  });
}
```

**Registration Flow**
```javascript
async function registerForTournament(tournamentId) {
  return await openContractCall({
    contractAddress: 'SP2...',
    contractName: 'game-tournament',
    functionName: 'register-for-tournament',
    functionArgs: [uintCV(tournamentId)],
  });
}
```

**Query Player Stats**
```javascript
import { callReadOnlyFunction, principalCV } from '@stacks/transactions';

async function getPlayerStats(playerAddress) {
  return await callReadOnlyFunction({
    contractAddress: 'SP2...',
    contractName: 'game-tournament',
    functionName: 'get-player-stats',
    functionArgs: [principalCV(playerAddress)],
  });
}
```

### Backend Services

**Tournament Monitor**
- Track tournament status changes
- Notify players of tournament starts
- Alert organizers when end-block reached

**Match Automation**
- Generate match pairings
- Schedule rounds
- Validate match results

**Leaderboard Service**
- Calculate real-time rankings
- Update game-type specific leaderboards
- Generate tournament brackets

## Tournament Organization Best Practices

### For Organizers

**Planning Phase**
1. Choose appropriate entry fee for prize pool
2. Set realistic start block (allow registration time)
3. Calculate duration based on expected rounds
4. Define prize distribution structure before creation

**Registration Phase**
1. Promote tournament to attract players
2. Monitor registration count
3. Ensure minimum viable participants
4. Can cancel if insufficient sign-ups

**Active Phase**
1. Create and schedule matches promptly
2. Verify and submit results quickly
3. Handle disputes fairly
4. Keep participants informed

**Completion Phase**
1. Verify all matches completed
2. Assign final ranks accurately
3. Distribute prizes only after end-block
4. Ensure prize distribution map is set

### For Players

**Before Registration**
1. Check entry fee amount
2. Verify tournament timing
3. Review game type and format
4. Understand prize structure

**During Tournament**
1. Monitor match schedule
2. Report results honestly
3. Track your ELO changes
4. Stay available for matches

**After Tournament**
1. Verify final rank
2. Claim prizes promptly
3. Review performance statistics
4. Check leaderboard standing

## Security Features

- **Authorization Controls**: Only organizers can start, distribute, or cancel tournaments
- **Status Validation**: Functions enforce correct tournament status transitions
- **Duplicate Prevention**: Players cannot register twice for same tournament
- **Immutable Results**: Match results cannot be changed once submitted
- **Time-based Controls**: Tournaments cannot start early or distribute prizes prematurely
- **ELO Protection**: Default initialization prevents negative ratings

## Technical Specifications

- **Maximum Tournament Name**: 128 characters
- **Game Type Length**: 64 characters
- **Status Options**: "registration", "active", "completed", "cancelled"
- **Default Player ELO**: 1000
- **ELO Win Adjustment**: +25
- **ELO Loss Adjustment**: -15
- **Tournament Timing**: Block-height based

## Known Limitations

1. **Match Creation**: Not automated - requires external match pairing logic
2. **Participant Counting**: Helper function returns u0 - needs implementation
3. **Bracket Generation**: Must be handled off-chain or in separate functions
4. **Prize Distribution**: Requires manual rank assignment before claiming
5. **Refunds**: No automatic refund mechanism for cancelled tournaments
6. **ELO Simplicity**: Basic +25/-15 model, doesn't account for opponent strength

## Development & Testing

### Prerequisites
- Clarinet CLI installed
- Stacks wallet with testnet tokens
- Understanding of tournament bracket systems

### Local Testing
```bash
# Validate contract
clarinet check

# Run tests
clarinet test

# Interactive console
clarinet console
```

### Deployment
```bash
# Testnet deployment
clarinet deploy --testnet

# Mainnet deployment
clarinet deploy --mainnet
```

## Roadmap

**Phase 1** (Current)
- Basic tournament creation and management
- Player registration and match tracking
- ELO rating system
- Prize distribution framework

**Phase 2** (Planned)
- Automated bracket generation
- Double elimination support
- Team tournaments
- Live scoring integration
- Automated refunds for cancelled tournaments

**Phase 3** (Future)
- NFT tournament badges
- Streaming integration
- Sponsorship mechanisms
- DAO governance for disputes
- Cross-chain tournament bridges
- Advanced ELO with opponent weighting

## Use Cases

### Esports Organizations
Host professional tournaments with transparent prize pools and verifiable results.

### Game Communities
Organize community events with fair matchmaking and automated prize distribution.

### Streaming Platforms
Integrate blockchain-verified tournaments for viewer engagement and participation.

### Competitive Gamers
Build reputation through ELO ratings and tournament history visible on-chain.

## FAQ

**Q: How are tournament brackets created?**
A: Currently requires off-chain bracket generation with match creation. Future versions will include automated bracket generation.

**Q: What happens if a player doesn't show up for a match?**
A: The organizer or match system should submit a forfeit result (0 score for absent player).

**Q: Can I change the entry fee after creating a tournament?**
A: No, tournament parameters are immutable after creation.

**Q: How long should I set the tournament duration?**
A: Consider: (number of rounds × average match time) + buffer for delays. Use block height (≈10 min per block).

**Q: What if the tournament is cancelled?**
A: Tournament status changes to "cancelled". Refund mechanism should be implemented in frontend or separate function.

**Q: How is the winner determined?**
A: Match winners are determined by score comparison. Tournament winners should be set by organizer after all matches complete.

**Q: Can I have team tournaments?**
A: Current version supports 1v1 only. Team support planned for Phase 2.

## Contributing

Contributions welcome! Priority areas:
- Automated bracket generation
- Enhanced ELO calculations
- Team tournament support
- Refund mechanisms
- Participant counting implementation

## License

MIT License - Open source and free to use

## Support

- **Documentation**: This README
- **Smart Contract**: View on Stacks Explorer
- **Issues**: GitHub Issues
- **Community**: Discord/Telegram

---

**Disclaimer**: This smart contract is provided as-is for tournament management. Organizers are responsible for ensuring fair play, handling disputes, and complying with local regulations regarding gaming competitions and prize distributions.
