# Live Betting Pool with Dynamic Odds

## Overview
An advanced multi-outcome betting pool platform with real-time odds calculation, support for up to 10 different outcomes per event, and comprehensive risk management features. Ideal for complex sporting events with multiple possible results.

## Key Features

### 🎲 Advanced Betting System
- **Multi-Outcome Support**: Up to 10 different outcomes per betting pool
- **Dynamic Odds Calculation**: Real-time odds based on pool distribution
- **Incremental Betting**: Users can add to existing stakes
- **Live Pool Tracking**: Monitor all outcomes and their pools in real-time
- **Flexible Event Types**: Suitable for any multi-outcome event

### 📊 Risk Management
- **Minimum Bet Enforcement**: Prevents dust bets (1 STX minimum)
- **Pool Pause Mechanism**: Emergency pause for individual pools
- **Global Emergency Pause**: Platform-wide pause capability
- **Settlement Blocks**: Defined settlement periods
- **Oracle-Based Settlement**: Trusted oracle determines winners

### 💡 Transparency Features
- **Dynamic Odds Display**: Calculate current odds at any time
- **Potential Payout Calculator**: See potential winnings before claiming
- **User History Tracking**: Complete betting history per user
- **Outcome Statistics**: Bettor counts and total stakes per outcome

## Contract Functions

### Public Functions

#### `create-pool`
```clarity
(create-pool (event-name string) (description string) (end-block uint) 
             (settlement-block uint) (outcome-count uint) (outcome-names list) (oracle principal))
```
- **Access**: Any user (pool creator)
- **Purpose**: Create a new betting pool
- **Parameters**:
  - `event-name`: Name of event (max 100 characters)
  - `description`: Event description (max 200 characters)
  - `end-block`: Block when betting closes
  - `settlement-block`: Block when oracle can settle
  - `outcome-count`: Number of outcomes (2-10)
  - `outcome-names`: List of outcome names
  - `oracle`: Settlement authority
- **Returns**: Pool ID

#### `place-stake`
```clarity
(place-stake (pool-id uint) (outcome-id uint) (amount uint))
```
- **Access**: Any user
- **Purpose**: Bet on a specific outcome
- **Parameters**:
  - `pool-id`: Target betting pool
  - `outcome-id`: Chosen outcome (0 to outcome-count-1)
  - `amount`: Stake amount (minimum 1 STX)
- **Features**:
  - Can add to existing stakes
  - Updates user totals
  - Adjusts pool and outcome totals
  - Enforces betting deadline

#### `settle-pool`
```clarity
(settle-pool (pool-id uint) (winning-outcome uint))
```
- **Access**: Assigned oracle only
- **Purpose**: Declare the winning outcome
- **Requirements**:
  - Settlement block reached
  - Pool not already settled
  - Valid outcome ID
- **Effect**: Enables winnings claims

#### `claim-winnings`
```clarity
(claim-winnings (pool-id uint) (outcome-id uint))
```
- **Access**: Users who bet on winning outcome
- **Purpose**: Claim proportional share of total pool
- **Payout Formula**:
  ```
  payout = (your_stake × total_pool) / winning_outcome_pool
  ```
- **Requirements**: Pool settled, bet on winner, not claimed

#### `pause-pool` / `unpause-pool`
```clarity
(pause-pool (pool-id uint))
(unpause-pool (pool-id uint))
```
- **Access**: Pool creator
- **Purpose**: Pause/resume betting on specific pool
- **Use Cases**: Handle disputes, technical issues, or suspicious activity

#### `emergency-pause` / `emergency-unpause`
```clarity
(emergency-pause)
(emergency-unpause)
```
- **Access**: Contract owner only
- **Purpose**: Globally pause/resume entire platform
- **Use Cases**: Critical bugs, security incidents, upgrades

### Read-Only Functions

#### `get-pool`
Returns complete pool information including all statistics

#### `get-outcome`
Returns specific outcome data (name, total staked, bettor count)

#### `get-user-stake`
Returns user's stake on a specific outcome

#### `get-user-total`
Returns user's total activity in a pool (all outcomes)

#### `calculate-odds`
```clarity
(calculate-odds (pool-id uint) (outcome-id uint))
```
- **Returns**: Current odds in basis points (10000 = 1:1)
- **Formula**: `(total_pool × 10000) / outcome_pool`
- **Example**: Returns 25000 for 2.5:1 odds

#### `get-potential-payout`
```clarity
(get-potential-payout (pool-id uint) (outcome-id uint) (bettor principal))
```
- **Returns**: Potential winnings if chosen outcome wins
- **Useful for**: Decision-making before settlement

#### `is-paused`
Returns global pause status

#### `get-pool-count`
Returns total number of pools created

## Data Structures

### Betting Pool
```clarity
{
  event-name: string,
  description: string,
  start-block: uint,
  end-block: uint,
  settlement-block: uint,
  total-staked: uint,
  outcome-count: uint,
  winning-outcome: optional uint,
  settled: bool,
  paused: bool,
  oracle: principal,
  creator: principal
}
```

### Outcome Pool
```clarity
{
  name: string,
  total-staked: uint,
  bettor-count: uint
}
```

### User Stake
```clarity
{
  amount: uint,
  stake-block: uint,
  claimed: bool
}
```

### User Pool Totals
```clarity
{
  total-staked: uint,
  outcomes-bet: list of outcome IDs
}
```

## Usage Examples

### Creating a Pool
```clarity
(contract-call? .live-betting-pool create-pool
  "UFC 300 Main Event"
  "Jones vs Miocic - Heavyweight Championship"
  u1000000      ;; betting closes
  u1001000      ;; settlement block
  u3            ;; 3 outcomes
  (list "Jones by KO/TKO" "Jones by Decision" "Miocic Wins")
  'ST1PQHQ...)  ;; oracle
```

### Placing Stakes
```clarity
;; Initial stake: 5 STX on outcome 0
(contract-call? .live-betting-pool place-stake u1 u0 u5000000)

;; Add more: another 3 STX on same outcome
(contract-call? .live-betting-pool place-stake u1 u0 u3000000)
;; Total stake is now 8 STX on outcome 0
```

### Checking Odds
```clarity
;; Get current odds for outcome 0
(contract-call? .live-betting-pool calculate-odds u1 u0)
;; Returns: u15000 (1.5:1 odds)

;; Check potential payout
(contract-call? .live-betting-pool get-potential-payout 
  u1 u0 'ST1PQHQ...)
;; Returns: u12000000 (12 STX potential payout)
```

### Settlement & Claiming
```clarity
;; Oracle settles: outcome 0 wins
(contract-call? .live-betting-pool settle-pool u1 u0)

;; Winners claim
(contract-call? .live-betting-pool claim-winnings u1 u0)
```

### Emergency Controls
```clarity
;; Pool creator pauses their pool
(contract-call? .live-betting-pool pause-pool u1)

;; Platform owner global pause
(contract-call? .live-betting-pool emergency-pause)
```

## Odds Calculation Explained

### Understanding the Odds
Odds represent the payout multiplier if you win:

```
Odds = Total Pool / Outcome Pool
```

**Example Pool:**
- Total staked across all outcomes: 100 STX
- Outcome A pool: 40 STX
- Outcome B pool: 35 STX  
- Outcome C pool: 25 STX

**Odds:**
- Outcome A: 100 / 40 = 2.5x (2.5:1)
- Outcome B: 100 / 35 = 2.86x (2.86:1)
- Outcome C: 100 / 25 = 4.0x (4:1)

### Dynamic Nature
Odds change with each new bet:
1. More bets on an outcome → Lower odds (less risk)
2. Fewer bets on an outcome → Higher odds (more risk)

## Payout Calculation

### The Formula
```
Your Payout = (Your Stake × Total Pool) / Winning Pool
```

### Detailed Example
**Pool State:**
- Total Pool: 100 STX
- Outcome A Pool: 20 STX (you bet 10 STX here)
- Outcome B Pool: 80 STX

**Outcome A wins:**
```
Your Payout = (10 × 100) / 20 = 50 STX
Profit = 50 - 10 = 40 STX (4x return)
```

**Outcome B wins (if you had bet there):**
```
Your Payout = (10 × 100) / 80 = 12.5 STX
Profit = 12.5 - 10 = 2.5 STX (1.25x return)
```

## Advanced Features

### Incremental Betting
Users can add to existing stakes:
```clarity
;; First bet: 5 STX
(place-stake u1 u0 u5000000)

;; Later: add 3 more STX
(place-stake u1 u0 u3000000)

;; Total stake: 8 STX on outcome 0
```

### Multi-Outcome Tracking
Track all your bets in one pool:
```clarity
;; Bet on multiple outcomes
(place-stake u1 u0 u5000000)  ;; 5 STX on outcome 0
(place-stake u1 u2 u3000000)  ;; 3 STX on outcome 2

;; Query shows you bet on outcomes [0, 2]
(get-user-total u1 tx-sender)
```

### Flexible Event Types
Perfect for:
- **Combat Sports**: Multiple winning methods
- **Racing**: Top 3 finishers
- **Tournament Props**: Various achievement outcomes
- **Political Betting**: Multi-candidate races
- **Entertainment**: Award show winners

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u300 | err-owner-only | Contract owner only |
| u301 | err-not-found | Pool/stake not found |
| u302 | err-already-exists | Duplicate or already claimed |
| u303 | err-pool-closed | Betting period ended |
| u304 | err-insufficient-funds | Below minimum bet |
| u305 | err-invalid-outcome | Invalid outcome ID |
| u306 | err-already-settled | Pool already settled |
| u307 | err-not-settled | Pool not yet settled |
| u308 | err-paused | Pool or platform paused |

## Best Practices

### For Pool Creators
1. Choose descriptive event names and outcomes
2. Set reasonable end blocks (allow betting time)
3. Select trusted oracles
4. Use pause feature responsibly
5. Provide clear outcome definitions

### For Bettors
1. Check current odds before betting
2. Calculate potential payouts
3. Bet early for better odds (usually)
4. Monitor pool distribution
5. Claim winnings promptly after settlement

### For Oracles
1. Wait until settlement block
2. Verify results from multiple sources
3. Settle promptly after event conclusion
4. Use correct outcome IDs
5. Document settlement reasoning

## Security Considerations

- ✅ **Minimum Bet**: Prevents spam and dust attacks
- ✅ **Pause Mechanisms**: Multiple layers of protection
- ✅ **Oracle Authority**: Only authorized oracle can settle
- ✅ **Claim Protection**: One-time claim per user per outcome
- ✅ **Block-Based Timing**: Predictable and immutable deadlines
- ✅ **Stake Aggregation**: Supports multiple bets from same user

## Testing Checklist

- [ ] Create pools with various outcome counts
- [ ] Place stakes on multiple outcomes
- [ ] Test incremental staking
- [ ] Verify odds calculations
- [ ] Test minimum bet enforcement
- [ ] Verify betting deadline
- [ ] Test pool pause/unpause
- [ ] Test global emergency pause
- [ ] Verify oracle settlement
- [ ] Test payout calculations
- [ ] Verify claim protection
- [ ] Test potential payout calculator

## Gas Optimization

1. **Batch Operations**: Combine stakes when possible
2. **Early Settlement**: Settle promptly after events
3. **Prompt Claims**: Claim winnings without delay
4. **Reasonable Outcome Counts**: Use 3-5 outcomes typically

## Common Use Cases

### 1. UFC Fight Night
```clarity
Outcomes: ["Fighter A by KO", "Fighter A by Sub", 
           "Fighter A by Decision", "Fighter B Wins"]
```

### 2. Horse Racing
```clarity
Outcomes: ["Horse #1", "Horse #2", ... "Horse #10"]
```

### 3. Political Election
```clarity
Outcomes: ["Candidate A", "Candidate B", 
           "Candidate C", "Other"]
```

### 4. Tournament Prop
```clarity
Outcomes: ["Team scores 3+ goals", "Exactly 2 goals",
           "1 goal", "No goals"]
```

## Upgrade Path

Future enhancements could include:
- Multi-winner support
- Partial payouts for place/show
- Time-weighted odds
- Liquidity provider incentives
- Cross-pool arbitrage features

