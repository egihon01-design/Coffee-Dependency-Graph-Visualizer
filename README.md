# Coffee Dependency Graph Visualizer

Maps the correlation between cognitive function and caffeine blood levels through smart contract technology.

## Overview

The Coffee Dependency Graph Visualizer is a blockchain-based system built on the Stacks blockchain using Clarity smart contracts. This project provides a decentralized platform to track, analyze, and predict caffeine consumption patterns and their effects on cognitive performance.

## Project Description

This system maps the correlation between cognitive function and caffeine blood levels, helping users optimize their coffee consumption for peak performance. By leveraging blockchain technology, the platform ensures transparent and immutable tracking of caffeine intake and cognitive metrics.

## Smart Contracts

### 1. Headache Preemptive Strike Calculator

Predicts optimal cup timing to avoid withdrawal rage by analyzing consumption patterns and metabolic data.

**Key Features:**
- Tracks caffeine consumption timestamps
- Calculates withdrawal risk windows
- Recommends optimal next-cup timing
- Maintains user consumption history

### 2. Jitter to Productivity Curve Fitter

Identifies the sweet spot between 'alert' and 'vibrating' by analyzing the relationship between caffeine levels and productivity metrics.

**Key Features:**
- Records productivity metrics at various caffeine levels
- Calculates optimal caffeine dosage
- Identifies personal tolerance thresholds
- Tracks productivity patterns over time

## Technical Stack

- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet
- **Testing Framework:** Vitest

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/egihon01-design/Coffee-Dependency-Graph-Visualizer.git

# Navigate to project directory
cd Coffee-Dependency-Graph-Visualizer

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Open Clarinet console
clarinet console
```

## Project Structure

```
Coffee-Dependency-Graph-Visualizer/
├── contracts/
│   ├── headache-preemptive-strike-calculator.clar
│   └── jitter-to-productivity-curve-fitter.clar
├── tests/
│   ├── headache-preemptive-strike-calculator_test.ts
│   └── jitter-to-productivity-curve-fitter_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Usage

### Tracking Caffeine Consumption

Use the headache-preemptive-strike-calculator contract to log your coffee consumption and receive withdrawal prevention recommendations.

### Optimizing Productivity

Use the jitter-to-productivity-curve-fitter contract to find your optimal caffeine intake level that maximizes productivity without excessive jitters.

## Contract Functions

### Headache Preemptive Strike Calculator

- `log-consumption`: Record a caffeine intake event
- `get-next-cup-time`: Calculate optimal timing for next cup
- `get-withdrawal-risk`: Assess current withdrawal risk level
- `get-consumption-history`: Retrieve user's consumption log

### Jitter to Productivity Curve Fitter

- `record-productivity`: Log productivity metric at current caffeine level
- `calculate-optimal-dosage`: Determine ideal caffeine amount
- `get-productivity-curve`: Retrieve user's productivity data
- `assess-jitter-level`: Evaluate current stimulation level

## Testing

```bash
# Run all tests
npm test

# Run specific contract tests
clarinet test tests/headache-preemptive-strike-calculator_test.ts
```

## Deployment

### Testnet Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet
```

### Mainnet Deployment

```bash
# Deploy to mainnet (use with caution)
clarinet deploy --mainnet
```

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is open source and available under the MIT License.

## Acknowledgments

- Built with Clarinet by Hiro Systems
- Powered by the Stacks blockchain
- Inspired by coffee enthusiasts worldwide

## Contact

Project Link: [https://github.com/egihon01-design/Coffee-Dependency-Graph-Visualizer](https://github.com/egihon01-design/Coffee-Dependency-Graph-Visualizer)

## Disclaimer

This project is for educational and entertainment purposes. Always consult healthcare professionals for medical advice regarding caffeine consumption.
