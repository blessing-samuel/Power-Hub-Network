# Power Hub Network Smart Contract

A decentralized energy distribution platform built on the Stacks blockchain that enables operators to register power hubs, customers to consume energy, and facilitates automated payments with a built-in loyalty rewards system.

## Overview

The Power Hub Network smart contract manages a peer-to-peer energy marketplace where:
- Operators can register and manage power distribution hubs
- Customers can deposit funds, consume energy, and earn loyalty points
- Automated payment processing with platform fee distribution
- Community-driven quality assurance through hub reviews

## Key Features

### For Hub Operators
- **Hub Registration**: Register power hubs with custom pricing and capacity
- **Dynamic Pricing**: Update energy rates in real-time
- **Status Management**: Enable/disable hubs as needed
- **Revenue Tracking**: Automatic earnings accumulation after platform fees
- **Withdrawal System**: Withdraw accumulated earnings on-demand

### For Customers
- **Prepaid System**: Deposit funds before energy consumption
- **Transaction Management**: Start and end energy transactions seamlessly
- **Loyalty Rewards**: Earn points (10% by default) on every transaction
- **Point Redemption**: Convert loyalty points back to account balance
- **Hub Reviews**: Rate hubs from 1-5 stars to help other customers

### Platform Features
- **Automated Fee Collection**: 5% platform fee on all transactions
- **Revenue Distribution**: Automatic split between operators and platform
- **Rating System**: Transparent average ratings for all hubs
- **Balance Management**: Secure fund deposits and withdrawals

## Core Functions

### Hub Management

#### `register-hub`
```clarity
(register-hub (address (string-ascii 100)) (rate-per-unit uint) (output-capacity uint))
```
Register a new power hub with location, pricing per energy unit, and power output capacity.

**Returns:** Hub ID (uint)

#### `update-hub-rate`
```clarity
(update-hub-rate (hub-id uint) (new-rate uint))
```
Update the energy rate for your hub. Only callable by hub operator.

#### `toggle-hub-status`
```clarity
(toggle-hub-status (hub-id uint))
```
Enable or disable your hub. Only callable by hub operator.

### Customer Operations

#### `deposit-funds`
```clarity
(deposit-funds (amount uint))
```
Deposit STX tokens into your customer account for future energy transactions.

#### `start-transaction`
```clarity
(start-transaction (hub-id uint))
```
Initiate an energy consumption transaction at a specific hub.

**Returns:** Transaction ID (uint)

#### `end-transaction`
```clarity
(end-transaction (transaction-id uint) (units-delivered uint))
```
Complete a transaction by specifying energy units consumed. Automatically:
- Calculates final charge based on hub's rate
- Deducts payment from customer balance
- Distributes earnings to operator (minus 5% platform fee)
- Awards loyalty points to customer
- Transfers payment to hub operator

**Returns:** Final charge amount (uint)

#### `redeem-loyalty`
```clarity
(redeem-loyalty (points uint))
```
Convert loyalty points to account balance (1:1 ratio).

#### `rate-hub`
```clarity
(rate-hub (hub-id uint) (stars uint))
```
Rate a hub from 1-5 stars. Contributes to the hub's average rating.

### Operator Functions

#### `withdraw-earnings`
```clarity
(withdraw-earnings (hub-id uint) (amount uint))
```
Withdraw accumulated earnings from your hub. Only callable by hub operator.

### Admin Functions

#### `set-loyalty-rate`
```clarity
(set-loyalty-rate (new-rate uint))
```
Adjust the loyalty rewards percentage (0-100%). Default: 10%

#### `set-service-fee`
```clarity
(set-service-fee (new-fee uint))
```
Adjust the platform service fee percentage (0-100%). Default: 5%

## Read-Only Functions

- `get-hub (hub-id uint)` - Retrieve hub details
- `get-transaction (transaction-id uint)` - Retrieve transaction details
- `get-customer-deposit (customer principal)` - Check customer balance
- `get-loyalty-points (customer principal)` - Check loyalty points balance
- `get-hub-review (hub-id uint)` - Get average rating and review count
- `get-hub-count` - Total number of registered hubs
- `get-transaction-count` - Total number of transactions

## Error Codes

- `u100` - Admin privileges required
- `u101` - Record not found
- `u102` - Access denied (unauthorized)
- `u103` - Insufficient balance
- `u104` - Hub currently in use
- `u105` - Invalid input parameters
- `u106` - Transaction already ongoing
- `u107` - Hub is disabled/not operational

## Transaction Flow

1. **Customer deposits funds** using `deposit-funds`
2. **Customer starts transaction** at desired hub using `start-transaction`
3. **Energy is consumed** at the physical hub location
4. **Customer ends transaction** with `end-transaction`, providing units consumed
5. **Smart contract automatically:**
   - Calculates total cost
   - Deducts from customer balance
   - Calculates and deducts 5% platform fee
   - Transfers remaining 95% to hub operator
   - Awards loyalty points to customer (10% of total cost)
   - Updates hub's accumulated earnings
   - Records transaction details

## Economics

### Fee Structure
- **Platform Fee**: 5% of each transaction (configurable by admin)
- **Operator Earnings**: 95% of transaction cost (after platform fee)

### Loyalty Program
- **Earning Rate**: 10% of transaction cost in loyalty points (configurable by admin)
- **Redemption**: 1 loyalty point = 1 unit of account balance
- **Usage**: Redeemed points can be used for future energy transactions

## Security Features

- **Access Control**: Hub operators can only modify their own hubs
- **Balance Validation**: Transactions fail if customer has insufficient funds
- **Authorization Checks**: Only transaction initiator can end their transaction
- **Input Validation**: All parameters validated before execution
- **Hub Status**: Disabled hubs cannot accept new transactions

## Use Cases

1. **Electric Vehicle Charging Networks**: Decentralized EV charging infrastructure
2. **Solar Energy Distribution**: P2P solar energy sharing communities
3. **Battery Swap Stations**: Automated payment for battery exchange services
4. **Microgrid Management**: Local energy distribution with transparent pricing
5. **Green Energy Marketplaces**: Community-owned renewable energy hubs
