A decentralized platform enabling peer-to-peer furniture rental using blockchain technology. Each rental agreement is represented as an NFT access pass, providing verifiable ownership and access rights while tracking maintenance history and rental periods.

## Overview

This smart contract system allows furniture owners to list their items for rent, tenants to acquire rental passes as NFTs, and both parties to track maintenance records transparently on-chain. The system handles deposits, rental periods, and automatic refunds based on furniture condition.

## Features

### Furniture Listing Management
- Register furniture items with detailed metadata (category, condition, daily rate)
- Update availability status
- Set minimum and maximum rental periods
- Track total rental days and revenue per item

### NFT-Based Rental Passes
- Each active rental is represented as a unique NFT
- Passes encode rental start/end dates and furniture ID
- Non-transferable during active rental period
- Automatic expiration tracking

### Security Deposits
- Configurable deposit amounts per furniture item
- Automatic refund upon successful rental completion
- Partial refund mechanism based on maintenance claims
- Escrow holding during rental period

### Maintenance Tracking
- Log maintenance requests with severity levels
- Link maintenance records to specific rental periods
- Immutable maintenance history per furniture item
- Cost tracking and responsibility assignment

### Search and Discovery
- Browse available furniture by category
- Filter by price range
- View rental history and maintenance records
- Check furniture condition scores

## Core Functions

### Owner Functions
- `register-furniture` - Add new furniture to marketplace
- `update-availability` - Toggle furniture listing status
- `update-condition` - Adjust furniture condition rating
- `process-maintenance-claim` - Handle maintenance requests

### Renter Functions
- `initiate-rental` - Start rental and mint NFT pass
- `complete-rental` - End rental and trigger deposit refund
- `submit-maintenance-request` - Report furniture issues

### Public Read Functions
- `get-furniture-details` - Retrieve full furniture information
- `get-rental-pass-info` - Check rental pass validity and details
- `get-maintenance-history` - View all maintenance records for furniture
- `check-rental-status` - Verify if rental is active

## Data Structures

### Furniture Item
- Owner principal
- Category (sofa, bed, desk, chair, table, storage)
- Daily rental rate (STX)
- Deposit amount (STX)
- Condition score (0-100)
- Availability status
- Minimum/maximum rental days
- Maintenance count
- Total rental days
- Total revenue earned

### Rental Pass (NFT)
- Unique token ID
- Renter principal
- Furniture ID
- Rental start block
- Rental end block
- Deposit amount held
- Active status
- Maintenance requests count

### Maintenance Record
- Furniture ID
- Rental pass ID
- Reporter principal
- Issue description
- Severity level (minor, moderate, severe)
- Resolution status
- Cost estimate
- Reported block height

## Technical Specifications

- **Contract Language**: Clarity
- **Network**: Stacks Blockchain
- **Token Standard**: NFT (Non-Fungible Token)
- **Payment Currency**: STX (Stacks tokens)

## Usage Example

1. **Furniture Owner** registers a sofa with 10 STX/day rate and 50 STX deposit
2. **Renter** discovers the sofa and initiates a 7-day rental (70 STX + 50 STX deposit)
3. **System** mints an NFT rental pass valid for 7 days
4. **Renter** uses furniture during rental period
5. **Renter** reports a small tear (maintenance request logged)
6. **Renter** completes rental after 7 days
7. **System** refunds deposit minus 10 STX for repair, transfers 70 STX to owner

## Security Considerations

- Only furniture owners can update their items
- Rental passes are non-transferable during active period
- All payments held in contract escrow
- Maintenance history is immutable
- Automatic expiration prevents rental extension disputes

## Development

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Setup
```bash
npm install
```

### Check Contract Syntax
```bash
clarinet check
```

### Run Tests
```bash
npm test
```

## Contract Architecture

The system uses a single-contract design with clear separation of concerns:
- Furniture inventory management
- NFT rental pass lifecycle
- Payment and deposit escrow
- Maintenance record keeping
- Public query interface

All data is stored on-chain, providing full transparency and auditability for all marketplace participants.
