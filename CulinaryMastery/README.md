# CulinaryMastery Smart Contract

A comprehensive recipe innovation and culinary achievement smart contract system built on Stacks blockchain, featuring flavor-based rewards, cooking challenges, and NFT badges for culinary achievements.

## Overview

CulinaryMastery is a gamified culinary platform that allows chefs to participate in cooking challenges, earn flavor points, collect culinary badges as NFTs, and build their reputation through various cuisine styles. The contract manages cooking competitions with different themes, rewards participants with flavor essences, and tracks culinary mastery across different cooking styles.

## Features

### 🏆 NFT Badge System
- **Culinary Badges**: Unique NFT tokens representing participation and achievements in cooking challenges
- **Flavor Essences**: Special NFT tokens representing accumulated culinary expertise
- **Badge Collection**: Each chef can collect up to 100 unique badges

### 🍳 Cooking Challenges
- **Themed Competitions**: Create challenges with specific recipe themes and cuisine styles
- **Limited Participation**: Set maximum number of participants per challenge
- **Flavor Point Rewards**: Earn flavor points based on challenge difficulty and cuisine multipliers
- **Multi-Cuisine Support**: Challenges can incorporate up to 10 different cuisine styles

### 🌶️ Flavor System
- **Flavor Points**: Earned through challenge participation and consumed for various activities
- **Cuisine Multipliers**: Bonus points based on specific cuisine styles in challenges
- **Style Mastery**: Track expertise across different cooking styles
- **Flavor Balance**: Monitor available vs. used flavor points

## Contract Architecture

### Data Structures

#### Maps
- `cooking-challenges`: Stores challenge details including theme, dates, and participant limits
- `chef-badges`: Tracks NFT badges owned by each chef
- `chef-flavors`: Manages flavor points and cuisine mastery for each chef
- `challenge-chefs`: Lists participants in each challenge
- `cuisine-multipliers`: Defines bonus multipliers for different cuisine styles

#### NFT Tokens
- `culinary-badge`: Represents cooking challenge achievements
- `flavor-essence`: Represents accumulated culinary expertise

### Constants

#### Error Codes
- `ERR-UNAUTHORIZED-ACCESS (100)`: Only contract owner can perform administrative functions
- `ERR-CHALLENGE-CLOSED (101)`: Challenge is full or no longer accepting participants
- `ERR-ALREADY-PARTICIPATING (102)`: Chef has already joined this challenge
- `ERR-INSUFFICIENT-FLAVORS (103)`: Not enough flavor points for the requested action
- `ERR-FLAVOR-DISTRIBUTION-FAILED (104)`: Error in calculating or distributing flavor rewards
- `ERR-INVALID-CHALLENGE-PARAMS (105)`: Invalid parameters provided for challenge creation
- `ERR-CUISINE-NOT-EXISTS (106)`: Referenced cuisine style doesn't exist
- `ERR-INVALID-CUISINE-STYLE (107)`: Invalid cuisine style format or length

#### Validation Limits
- `MAX-RECIPE-THEME-LENGTH`: 50 characters
- `MAX-CHEFS`: 1000 participants per challenge
- `MAX-FLAVOR-POINTS`: 10,000 points per challenge
- `MAX-CUISINE-STYLES`: 10 styles per challenge
- `MAX-MULTIPLIER-STRENGTH`: 5x multiplier maximum
- `MAX-CUISINE-STYLE-LENGTH`: 20 characters

## Public Functions

### Administrative Functions

#### `set-cuisine-multiplier`
```clarity
(set-cuisine-multiplier (cuisine-style (string-ascii 20)) (strength uint))
```
Sets bonus multipliers for specific cuisine styles.
- **Access**: Contract owner only
- **Parameters**:
  - `cuisine-style`: Name of the cuisine (max 20 chars)
  - `strength`: Multiplier value (1-5)
- **Returns**: `(ok cuisine-style)` or error

#### `create-cooking-challenge`
```clarity
(create-cooking-challenge 
    (recipe-theme (string-ascii 50)) 
    (start-date uint) 
    (max-chefs uint) 
    (flavor-points uint)
    (cuisine-styles (list 10 (string-ascii 20))))
```
Creates a new cooking challenge with specified parameters.
- **Access**: Contract owner only
- **Parameters**:
  - `recipe-theme`: Challenge theme (max 50 chars)
  - `start-date`: Block height when challenge begins
  - `max-chefs`: Maximum participants (1-1000)
  - `flavor-points`: Base reward points (1-10,000)
  - `cuisine-styles`: List of applicable cuisine styles (max 10)
- **Returns**: `(ok challenge-id)` or error

### Chef Functions

#### `enter-cooking-challenge`
```clarity
(enter-cooking-challenge (challenge-id uint))
```
Allows a chef to join an open cooking challenge.
- **Access**: Any principal
- **Parameters**:
  - `challenge-id`: ID of the challenge to join
- **Effects**:
  - Mints a unique culinary badge NFT
  - Awards flavor points based on challenge and cuisine multipliers
  - Updates chef's badge collection and flavor balance
- **Returns**: `(ok badge-id)` or error

#### `consume-flavors`
```clarity
(consume-flavors (points uint))
```
Consumes flavor points for various culinary activities.
- **Access**: Any principal (for their own flavors)
- **Parameters**:
  - `points`: Number of flavor points to consume
- **Returns**: `(ok points)` or error

## Read-Only Functions

### `get-chef-badges`
```clarity
(get-chef-badges (chef principal))
```
Returns all badges owned by a specific chef.

### `get-chef-flavors`
```clarity
(get-chef-flavors (chef principal))
```
Returns flavor point balance and cuisine mastery for a chef.

### `get-challenge-details`
```clarity
(get-challenge-details (challenge-id uint))
```
Returns complete information about a specific challenge.

### `get-cuisine-multiplier`
```clarity
(get-cuisine-multiplier (cuisine-style (string-ascii 20)))
```
Returns the multiplier value for a specific cuisine style.

## Usage Examples

### Setting Up Cuisine Multipliers
```clarity
;; Set bonus multipliers for different cuisines
(contract-call? .culinary-mastery set-cuisine-multiplier "italian" u2)
(contract-call? .culinary-mastery set-cuisine-multiplier "japanese" u3)
(contract-call? .culinary-mastery set-cuisine-multiplier "french" u2)
```

### Creating a Challenge
```clarity
;; Create a fusion cooking challenge
(contract-call? .culinary-mastery create-cooking-challenge 
    "Asian Fusion Appetizers"
    u1000100  ;; Start at block 1,000,100
    u50       ;; Max 50 chefs
    u500      ;; Base 500 flavor points
    (list "asian" "fusion" "appetizer"))
```

### Participating in a Challenge
```clarity
;; Join challenge #1
(contract-call? .culinary-mastery enter-cooking-challenge u1)
```

### Using Flavor Points
```clarity
;; Consume 100 flavor points for an activity
(contract-call? .culinary-mastery consume-flavors u100)
```

### Checking Chef Status
```clarity
;; Get chef's badges
(contract-call? .culinary-mastery get-chef-badges 'ST1CHEF...)

;; Check flavor balance
(contract-call? .culinary-mastery get-chef-flavors 'ST1CHEF...)
```

## Technical Details

### Flavor Point Calculation
Flavor points are calculated using the formula:
```
Total Flavors = Base Points × (1 + Cuisine Bonus)
```
Where Cuisine Bonus is the sum of all applicable cuisine multipliers in the challenge.

### NFT Badge System
- Each challenge participation results in a unique badge NFT
- Badges are permanently associated with the chef's address
- Badge IDs are sequential and globally unique

### Challenge Lifecycle
1. **Creation**: Owner creates challenge with parameters
2. **Registration**: Chefs join until max capacity reached
3. **Participation**: Chefs receive badges and flavor points automatically
4. **Completion**: Challenge closes when full or manually closed

## Security Features

- **Access Control**: Administrative functions restricted to contract owner
- **Input Validation**: All parameters validated against defined limits
- **Participation Control**: Prevents duplicate entries in same challenge
- **Resource Management**: Tracks and validates flavor point balances

## Deployment Considerations

1. **Initial Setup**: Deploy contract and set initial cuisine multipliers
2. **Challenge Management**: Regular creation of new challenges to maintain engagement
3. **Flavor Economy**: Monitor flavor point distribution and consumption patterns
4. **Cuisine Evolution**: Add new cuisine styles as the platform grows

## Integration Possibilities

- **Front-end DApps**: Build user interfaces for challenge browsing and participation
- **Recipe Platforms**: Integrate with existing recipe sharing platforms
- **Culinary Schools**: Use for educational gamification
- **Restaurant Networks**: Corporate challenges for chef teams
- **Social Features**: Chef rankings, achievement showcases, and community features
