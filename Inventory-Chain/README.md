# Supply Chain Inventory Manager Smart Contract

## Overview

The Supply Chain Inventory Manager is a comprehensive blockchain-based inventory tracking system built on the Stacks blockchain using Clarity smart contract language. It provides real-time stock monitoring, supplier management, automatic reorder alerts, and complete transaction history for supply chain operations.

## Key Features

- Multi-user access control with role-based permissions
- Supplier registration and management
- Inventory item tracking with detailed metadata
- Stock quantity management (add, remove, transfer)
- Automated reorder threshold monitoring
- Complete transaction history logging
- Batch operations for efficient updates
- Emergency inventory adjustments (owner-only)

## Architecture

### Data Structures

**Inventory Records**
- Unique item identifier
- Product name and description
- Current quantity in stock
- Reorder threshold level
- Unit price
- Associated supplier
- Creation and update timestamps

**Supplier Records**
- Unique supplier identifier
- Company name
- Contact information
- Active status flag
- Registration timestamp

**Transaction Records**
- Transaction identifier
- Associated item
- Transaction type (in/out/adjust)
- Quantity involved
- Execution timestamp
- Executing user

### Access Control

The contract implements a two-tier authorization system:

1. **Contract Owner**: Has full administrative rights including emergency functions
2. **Authorized Users**: Can perform standard inventory operations

## Error Codes

| Code | Description |
|------|-------------|
| u100 | Unauthorized access attempt |
| u101 | Resource not found |
| u102 | Insufficient inventory for operation |
| u103 | Invalid quantity value |
| u104 | Duplicate item exists |
| u105 | Supplier does not exist |
| u106 | Invalid price value |
| u107 | Invalid threshold value |
| u108 | Invalid name format |
| u109 | Invalid description format |
| u110 | Identical item transfer attempted |
| u111 | Invalid principal address |

## Public Functions

### User Management

**add-authorized-user**
```clarity
(add-authorized-user (user principal))
```
Grants inventory management permissions to a user. Owner-only function.

**remove-authorized-user**
```clarity
(remove-authorized-user (user principal))
```
Revokes inventory management permissions. Owner-only function.

### Supplier Management

**add-supplier**
```clarity
(add-supplier (name (string-ascii 100)) (contact (string-ascii 100)))
```
Registers a new supplier in the system.

**update-supplier**
```clarity
(update-supplier (id uint) (name (string-ascii 100)) (contact (string-ascii 100)) (active bool))
```
Updates existing supplier information and status.

### Inventory Management

**add-item**
```clarity
(add-item (name (string-ascii 50)) (description (string-ascii 200)) 
          (initial-quantity uint) (threshold uint) (price uint) (supplier-id uint))
```
Creates a new inventory item with initial stock.

**update-item**
```clarity
(update-item (id uint) (name (string-ascii 50)) (description (string-ascii 200)) 
             (threshold uint) (price uint))
```
Updates item details without modifying quantity.

**restock-item**
```clarity
(restock-item (id uint) (quantity uint))
```
Adds stock quantity to an existing item.

**remove-stock**
```clarity
(remove-stock (id uint) (quantity uint))
```
Removes stock quantity from an item. Fails if insufficient stock.

**transfer-stock**
```clarity
(transfer-stock (from-id uint) (to-id uint) (quantity uint))
```
Transfers stock between two inventory items.

**batch-update-thresholds**
```clarity
(batch-update-thresholds (updates (list 10 { item-id: uint, reorder-threshold: uint })))
```
Updates reorder thresholds for multiple items in a single transaction.

**force-set-quantity**
```clarity
(force-set-quantity (id uint) (quantity uint))
```
Emergency function to directly set stock quantity. Owner-only.

## Read-Only Functions

**get-supplier**
```clarity
(get-supplier (id uint))
```
Retrieves supplier information by ID.

**get-item**
```clarity
(get-item (id uint))
```
Retrieves item information by ID.

**get-transaction**
```clarity
(get-transaction (id uint))
```
Retrieves transaction details by ID.

**is-below-threshold**
```clarity
(is-below-threshold (id uint))
```
Checks if an item's stock is below its reorder threshold.

**get-stock-level**
```clarity
(get-stock-level (id uint))
```
Returns the current stock quantity for an item.

**get-item-value**
```clarity
(get-item-value (id uint))
```
Calculates total inventory value (quantity × unit price).

**is-user-authorized**
```clarity
(is-user-authorized (user principal))
```
Checks if a user has authorization to modify inventory.

**get-next-item-id**
```clarity
(get-next-item-id)
```
Returns the next available item ID.

**get-next-supplier-id**
```clarity
(get-next-supplier-id)
```
Returns the next available supplier ID.

**get-next-transaction-id**
```clarity
(get-next-transaction-id)
```
Returns the next available transaction ID.

## Usage Examples

### Initial Setup

1. Deploy the contract (deployer becomes the owner)
2. Add authorized users for inventory management
3. Register suppliers
4. Add inventory items

### Daily Operations

1. Monitor stock levels using `get-stock-level`
2. Check for items below threshold using `is-below-threshold`
3. Restock items as needed using `restock-item`
4. Remove stock for sales/usage using `remove-stock`
5. Review transaction history using `get-transaction`

### Administrative Tasks

1. Update supplier information using `update-supplier`
2. Modify item details using `update-item`
3. Batch update thresholds using `batch-update-thresholds`
4. Handle discrepancies using `force-set-quantity` (emergency only)

## Validation Rules

**String Validation**
- Product names: 1-50 characters
- Descriptions: 1-200 characters
- Company names: 1-100 characters
- Contact info: 1-100 characters

**Numeric Validation**
- Quantities: Non-negative integers
- Prices: Positive integers
- Thresholds: Non-negative integers

**Business Rules**
- Items must have valid associated suppliers
- Stock cannot be removed beyond available quantity
- Transfer operations require sufficient source inventory
- Users must be authorized for modifications
- Principal addresses cannot be the burn address

## Security Considerations

- All state-modifying functions check authorization
- Owner has exclusive access to emergency functions
- Transaction history is immutable once recorded
- Principal validation prevents invalid address usage
- Numeric validations prevent overflow scenarios

## Transaction History

All inventory movements are automatically logged with:
- Transaction type (in/out/adjust)
- Quantity involved
- Block height timestamp
- Executing user principal

This provides complete audit trail and traceability for compliance and analysis.

## Limitations

- Maximum 10 items per batch threshold update
- String length constraints as specified above
- No built-in query functions for filtering or searching
- Transaction history must be retrieved by ID