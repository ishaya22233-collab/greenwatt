# GreenWatt - Renewable Credits Trading Platform 🗂️

A comprehensive blockchain-based renewable energy credits trading system built on Stacks blockchain using Clarity smart contracts. GreenWatt enables producers and consumers to trade solar and wind power output credits in a transparent, decentralized marketplace.

## Overview

GreenWatt revolutionizes the renewable energy market by providing a decentralized platform where:

- **Energy Producers** can mint and sell renewable energy credits (RECs) from their solar panels and wind turbines
- **Energy Consumers** can purchase verified renewable energy credits to offset their carbon footprint
- **Trading** occurs in a transparent, automated marketplace with real-time price discovery
- **Verification** ensures all credits are backed by actual renewable energy production

## System Architecture

The platform consists of two main smart contracts working together:

### 1. Energy Credits Contract (`energy-credits.clar`)
- **Credit Minting**: Energy producers can mint RECs based on verified production data
- **Credit Management**: Track ownership, metadata, and verification status of all credits
- **Producer Registration**: Register and manage renewable energy producers
- **Verification System**: Ensure credits are backed by actual renewable energy production

### 2. Credits Marketplace Contract (`credits-marketplace.clar`)
- **Trading Platform**: Buy and sell renewable energy credits with automated matching
- **Price Discovery**: Real-time market pricing based on supply and demand
- **Order Management**: Create, modify, and cancel buy/sell orders
- **Transaction History**: Complete audit trail of all trading activities

## Key Features

### For Energy Producers 🌱
- **Easy Registration**: Simple process to register as a renewable energy producer
- **Automated Minting**: Mint credits based on verified energy production data
- **Production Tracking**: Monitor and track renewable energy output
- **Revenue Generation**: Sell excess credits in the open marketplace

### for Energy Consumers 💚
- **Credit Purchase**: Buy verified renewable energy credits to offset consumption
- **Portfolio Management**: Track owned credits and carbon offset achievements
- **Market Access**: Access to competitive pricing in the decentralized marketplace
- **Verification**: Full transparency of credit origins and production data

### For the Market 📊
- **Decentralized Trading**: No central authority controlling the marketplace
- **Transparent Pricing**: Real-time price discovery based on market dynamics
- **Low Fees**: Minimal trading fees compared to traditional energy credit markets
- **Global Access**: Anyone can participate in the renewable energy economy

## Technical Implementation

### Smart Contract Features
- **Secure Transactions**: All trades are executed through smart contracts with built-in safety mechanisms
- **Data Integrity**: Immutable records of all energy production and trading activities
- **Automated Settlement**: Instant settlement of trades without intermediaries
- **Compliance Ready**: Built-in features to support regulatory compliance

### Credit Types Supported
- **Solar Credits**: Credits from photovoltaic solar energy production
- **Wind Credits**: Credits from wind turbine energy generation
- **Hybrid Credits**: Credits from combined renewable energy sources
- **Time-based Credits**: Credits with specific time stamps for peak/off-peak trading

## Getting Started

### Prerequisites
- Clarinet installed for smart contract development
- Node.js and npm for testing infrastructure
- Stacks wallet for blockchain interactions

### Installation
```bash
git clone <repository-url>
cd greenwatt
npm install
```

### Testing
```bash
clarinet check
npm test
```

### Deployment
Deploy contracts to Stacks testnet or mainnet using Clarinet deployment tools.

## Use Cases

### Residential Solar Owners
Homeowners with solar panels can mint and sell excess energy credits, creating a new revenue stream from their renewable energy investments.

### Corporate Sustainability
Companies can purchase verified renewable energy credits to meet their sustainability goals and carbon neutrality commitments.

### Energy Trading
Professional energy traders can participate in the renewable energy credit market with transparent pricing and automated execution.

### Grid Balancing
Utility companies can use the platform to balance renewable energy supply and demand across their networks.

## Market Benefits

### Environmental Impact 🌍
- **Carbon Reduction**: Accelerates adoption of renewable energy by creating economic incentives
- **Transparency**: Full traceability of renewable energy production and consumption
- **Efficiency**: Reduces waste by enabling trading of excess renewable energy production

### Economic Benefits 💰
- **New Revenue Streams**: Enables renewable energy producers to monetize excess production
- **Cost Reduction**: Provides consumers with competitive access to renewable energy credits
- **Market Growth**: Supports the growth of the renewable energy sector through improved economics

### Technology Benefits ⚡
- **Automation**: Smart contracts automate complex trading processes
- **Security**: Blockchain ensures secure and tamper-proof transactions
- **Scalability**: Platform can handle high volumes of trading activity
- **Innovation**: Enables new business models in the energy sector

## Security & Compliance

### Built-in Security
- Multi-layered validation of all transactions
- Protection against common smart contract vulnerabilities
- Secure storage of sensitive trading data

### Compliance Features
- Audit trails for regulatory reporting
- Support for various renewable energy certification standards
- Integration capabilities with existing energy management systems

## Contributing

GreenWatt is designed to support the growth of renewable energy markets through blockchain technology. The platform provides the infrastructure needed for a transparent, efficient, and accessible renewable energy credit trading system.

## License

This project is for educational and demonstration purposes, showcasing how blockchain technology can transform renewable energy markets.
