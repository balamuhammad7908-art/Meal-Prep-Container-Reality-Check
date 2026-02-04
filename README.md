# Meal Prep Container Reality Check

A blockchain-based system for tracking the eternal struggle between meal prep ambitions and actual execution. This smart contract project monitors the lifecycle of meal preparation efforts, from Sunday grocery store enthusiasm to Wednesday takeout capitulation, while detecting forgotten protein sources through container amnesia detection.

## 📋 Overview

The Meal Prep Container Reality Check system consists of two interconnected smart contracts that work together to provide transparency and accountability in meal preparation tracking:

1. **Sunday Motivation Decay Curve**: Measures the exponential drop in enthusiasm from the moment you leave the grocery store to when you inevitably order takeout
2. **Container Amnesia Detection**: Provides alerts when fridge archaeology reveals forgotten meals that have evolved beyond their original form

## 🎯 Purpose

This system addresses the universal human experience of ambitious meal prep plans that gradually decay into reality. By tracking key metrics on the blockchain, users can:

- Monitor their meal prep commitment levels over time
- Receive alerts about forgotten containers before they require hazmat disposal
- Track the correlation between Sunday motivation and Wednesday reality
- Build accountability through immutable records of meal prep attempts

## 🏗️ Architecture

### Contract 1: Sunday Motivation Decay Curve

This contract tracks and measures enthusiasm metrics throughout the meal prep lifecycle:

- **Baseline Recording**: Captures initial motivation levels at grocery store checkout
- **Time-Based Decay**: Automatically calculates motivation drop-off using exponential decay functions
- **Milestone Tracking**: Records key moments (meal prep completion, first skipped meal, takeout capitulation)
- **Statistical Analysis**: Generates decay curves to predict future behavior patterns

### Contract 2: Container Amnesia Detection

This contract provides container tracking and alert systems:

- **Container Registry**: Maintains records of all meal prep containers and their contents
- **Freshness Monitoring**: Tracks storage duration and estimated expiration timelines
- **Alert System**: Triggers notifications when containers exceed safe storage thresholds
- **Archaeological Mode**: Provides special handling for "discovered" containers of unknown age

## 🔧 Technical Details

### Smart Contract Features

- **Data Persistence**: All meal prep attempts and container data stored immutably on-chain
- **User Management**: Multi-user support with individual tracking profiles
- **Time-Based Logic**: Automated calculations based on block heights and timestamps
- **Event Notifications**: Alert system for critical container situations

### Data Structures

- **Motivation Records**: User ID, timestamp, initial enthusiasm score, current score, decay rate
- **Container Records**: Container ID, creation date, contents description, last inspection, alert status
- **Historical Metrics**: Aggregated data for pattern analysis and prediction

## 🚀 Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js and npm (for testing)
- A sense of humor about your meal prep failures

### Installation

```bash
# Clone the repository
git clone https://github.com/balamuhammad7908-art/Meal-Prep-Container-Reality-Check.git

# Navigate to project directory
cd Meal-Prep-Container-Reality-Check

# Install dependencies
npm install

# Run contract checks
clarinet check
```

### Usage

#### Recording Initial Motivation

```clarity
;; Record your Sunday grocery store enthusiasm
(contract-call? .sunday-motivation-decay-curve record-motivation u100)
```

#### Registering a Container

```clarity
;; Add a new meal prep container to tracking
(contract-call? .container-amnesia-detection register-container "chicken-and-rice-bowl")
```

#### Checking Container Status

```clarity
;; Get alert status for containers
(contract-call? .container-amnesia-detection check-container-freshness u1)
```

## 📊 Use Cases

1. **Personal Accountability**: Track your meal prep success rate over time
2. **Food Safety**: Prevent consumption of forgotten containers through automated alerts
3. **Behavior Analysis**: Identify patterns in meal prep commitment decay
4. **Community Challenges**: Compare decay curves with other meal preppers
5. **Research Data**: Aggregate anonymized data for studying meal prep behavior

## 🧪 Testing

```bash
# Run all tests
npm test

# Check contract syntax
clarinet check

# Run specific test suite
npm test -- sunday-motivation-decay-curve
```

## 📝 Contract Functions

### Sunday Motivation Decay Curve

- `record-motivation`: Log initial enthusiasm level
- `update-decay-rate`: Adjust decay calculation parameters
- `get-current-motivation`: Retrieve current enthusiasm score
- `calculate-decay`: Compute motivation loss over time
- `get-statistics`: Fetch historical decay patterns

### Container Amnesia Detection

- `register-container`: Add new container to tracking
- `update-inspection`: Record container check-in
- `check-freshness`: Evaluate container safety status
- `trigger-alert`: Activate notification for concerning containers
- `archaeological-discovery`: Special function for containers of unknown age

## 🤝 Contributing

Contributions are welcome! Whether you have ideas for new tracking metrics, improved decay algorithms, or better alert systems, feel free to submit a pull request.

## 📜 License

MIT License - Feel free to use this system to track your own meal prep journey

## 🙏 Acknowledgments

- Inspired by meal preppers everywhere who start each week with hope
- Dedicated to all the forgotten Tupperware containers still waiting in fridges worldwide
- Special thanks to the Sunday motivation that never quite makes it to Wednesday

## 🐛 Known Issues

- Cannot track containers hidden behind condiment bottles
- Decay curve accuracy decreases with each pizza delivery
- May cause existential questions about meal prep commitment

## 📞 Support

For questions, issues, or to share your meal prep success stories (we know they're rare), please open an issue on GitHub.

---

**Remember**: Every meal prep journey begins with Sunday motivation. Where it ends... well, that's what this system tracks.
