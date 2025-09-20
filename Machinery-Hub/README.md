# Farm Equipment Rental Smart Contract

## Overview

A comprehensive smart contract built on the Stacks blockchain for managing farm equipment rentals. This contract enables farmers to rent out their equipment to other farmers in a trustless, decentralized manner with built-in dispute resolution and reputation systems.

## Features

### Core Functionality
- **Equipment Registration**: Owners can register their farm equipment with detailed information
- **Rental Management**: Secure rental creation, extension, and return processes
- **Deposit System**: Automated deposit handling for equipment protection
- **Payment Processing**: Direct STX payments between renters and owners
- **Platform Fees**: Configurable platform fee system (default 5%)

### Advanced Features
- **Reputation System**: User reputation scores based on successful rentals
- **Review System**: Equipment rating and review functionality
- **Dispute Resolution**: Built-in dispute mechanism with admin resolution
- **User Verification**: Admin-controlled user verification system
- **Emergency Controls**: Emergency pause functionality for rentals

## Contract Architecture

### Data Structures

#### Equipment Map
Stores equipment information including:
- Owner details
- Equipment specifications (name, description, category)
- Pricing (daily rate, deposit required)
- Status tracking
- Location and rating information

#### Rentals Map
Manages rental transactions with:
- Rental period tracking
- Payment details
- Status management
- Return confirmation

#### User Profiles Map
Tracks user reputation including:
- Reputation score (0-1000)
- Total and successful rental counts
- Verification status

#### Reviews and Disputes Maps
Handles equipment reviews and dispute resolution

### Equipment Status Types
- `STATUS_AVAILABLE` (0): Available for rent
- `STATUS_RENTED` (1): Currently rented
- `STATUS_MAINTENANCE` (2): Under maintenance
- `STATUS_RETIRED` (3): No longer available

### Rental Status Types
- `RENTAL_ACTIVE` (0): Active rental
- `RENTAL_COMPLETED` (1): Successfully completed
- `RENTAL_OVERDUE` (2): Past due date
- `RENTAL_CANCELLED` (3): Cancelled rental

## Public Functions

### Equipment Management

#### `register-equipment`
```clarity
(register-equipment (name string-ascii) (description string-ascii) (category string-ascii) 
                   (daily-rate uint) (deposit-required uint) (location string-ascii))
```
Registers new equipment for rental.

**Parameters:**
- `name`: Equipment name (max 100 characters)
- `description`: Detailed description (max 500 characters)
- `category`: Equipment category (max 50 characters)
- `daily-rate`: Daily rental rate in STX
- `deposit-required`: Security deposit amount in STX
- `location`: Equipment location (max 200 characters)

**Returns:** Equipment ID

#### `update-equipment-status`
```clarity
(update-equipment-status (equipment-id uint) (new-status uint))
```
Updates equipment availability status (owner only).

#### `update-equipment-rates`
```clarity
(update-equipment-rates (equipment-id uint) (new-daily-rate uint) (new-deposit uint))
```
Updates rental rates for available equipment (owner only).

### Rental Management

#### `create-rental`
```clarity
(create-rental (equipment-id uint) (rental-days uint))
```
Creates a new rental agreement.

**Process:**
1. Validates equipment availability
2. Transfers deposit to contract
3. Transfers rental payment to owner
4. Updates equipment status to rented
5. Creates rental record

#### `return-equipment`
```clarity
(return-equipment (rental-id uint))
```
Returns rented equipment and releases deposit.

#### `extend-rental`
```clarity
(extend-rental (rental-id uint) (additional-days uint))
```
Extends active rental period with additional payment.

### Review System

#### `submit-review`
```clarity
(submit-review (equipment-id uint) (rating uint) (comment string-ascii))
```
Submits equipment review and rating (1-5 stars).

### Dispute Management

#### `create-dispute`
```clarity
(create-dispute (rental-id uint) (reason string-ascii))
```
Creates dispute for rental issues (renter or owner only).

## Admin Functions

### `resolve-dispute`
Resolves disputes with admin decision.

### `set-platform-fee-rate`
Sets platform fee percentage (max 20%).

### `verify-user`
Verifies user accounts for enhanced trust.

### `emergency-pause-rental`
Emergency function to cancel active rentals with refunds.

## Read-Only Functions

### Equipment Information
- `get-equipment`: Retrieve equipment details
- `get-equipment-review`: Get specific equipment reviews

### Rental Information
- `get-rental`: Retrieve rental details
- `get-user-profile`: Get user reputation and stats

### System Information
- `get-platform-fee-rate`: Current platform fee
- `get-contract-stats`: Overall contract statistics
- `get-dispute`: Dispute details

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR_UNAUTHORIZED | Unauthorized access |
| 101 | ERR_EQUIPMENT_NOT_FOUND | Equipment doesn't exist |
| 102 | ERR_EQUIPMENT_NOT_AVAILABLE | Equipment not available for rent |
| 103 | ERR_RENTAL_NOT_FOUND | Rental record not found |
| 104 | ERR_RENTAL_ALREADY_ACTIVE | Rental already in progress |
| 105 | ERR_INSUFFICIENT_PAYMENT | Insufficient payment amount |
| 106 | ERR_RENTAL_NOT_ACTIVE | Rental is not active |
| 107 | ERR_RENTAL_OVERDUE | Rental is overdue |
| 108 | ERR_INVALID_DURATION | Invalid rental duration |
| 109 | ERR_EQUIPMENT_IN_USE | Equipment currently in use |
| 110 | ERR_INVALID_DEPOSIT | Invalid deposit amount |
| 111 | ERR_DISPUTE_ALREADY_EXISTS | Dispute already exists |
| 112 | ERR_NOT_RENTER_OR_OWNER | Not authorized (not renter or owner) |
| 113 | ERR_INVALID_RATING | Invalid rating value |
| 114 | ERR_EQUIPMENT_ALREADY_EXISTS | Equipment already registered |
| 115 | ERR_INVALID_INPUT | Invalid input parameters |

## Security Features

### Input Validation
- Comprehensive parameter validation for all functions
- String sanitization for user inputs
- Range checks for numerical values
- Principal validation for user addresses

### Access Control
- Owner-only functions for equipment management
- Admin-only functions for system management
- Renter/owner validation for rental operations

### Financial Security
- Automated deposit handling
- Secure STX transfers
- Platform fee calculation and distribution
- Emergency fund recovery mechanisms

## Best Practices

### For Equipment Owners
- Provide accurate equipment descriptions
- Set competitive but fair pricing
- Maintain equipment in good condition
- Respond promptly to rental requests

### For Renters
- Review equipment details carefully
- Maintain good reputation score
- Return equipment on time
- Leave honest reviews

### For Platform Administrators
- Monitor disputes and resolve fairly
- Verify legitimate users
- Adjust platform fees based on market conditions
- Use emergency functions responsibly