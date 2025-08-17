# Inventorium - Decentralized Warehouse Inventory Management

A smart contract-based warehouse and inventory management system built on the Stacks blockchain, enabling decentralized tracking of inventory, stock reservations, and supplier management.

## Overview

Inventorium is a decentralized warehouse management system that allows multiple suppliers to register items, manage inventory, and control access to their stock. The system provides transparent, immutable tracking of inventory levels and reservations while maintaining supplier autonomy over their products.

### Key Benefits

- **Decentralized**: No single point of failure or control
- **Transparent**: All inventory movements are recorded on-chain
- **Supplier Autonomy**: Each supplier maintains control over their items
- **Access Control**: Granular permissions for warehouse workers
- **Real-time Tracking**: Instant updates on stock levels and reservations

## Features

### Core Functionality

- **Item Registration**: Suppliers can register new items with type and quantity
- **Stock Reservation**: Reserve inventory for orders or operations
- **Access Management**: Grant/revoke permissions for warehouse workers
- **Supplier Statistics**: Track item count and total stock per supplier
- **Warehouse Control**: Owner can open/close the entire warehouse
- **Item Lifecycle**: Mark items as discontinued while preserving history

### Access Control System

- **Warehouse Owner**: Can open/close the entire warehouse
- **Suppliers**: Full control over their registered items
- **Workers**: Limited access based on supplier-granted permissions

## Architecture

### Data Structures

#### Inventory Map
```clarity
{
  supplier: principal,
  item-type: (string-ascii 64),
  stock-quantity: uint,
  reserved-quantity: uint,
  registered-at: uint,
  available: bool
}
```

#### Supplier Inventory Map
```clarity
{
  item-count: uint,
  total-stock: uint
}
```

#### Warehouse Access Map
```clarity
{
  can-reserve: bool,
  reserve-limit: uint
}
```

### State Variables

- `total-items`: Running count of all registered items
- `warehouse-closed`: Global warehouse operational status

## Installation & Deployment

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) for local development
- Stacks wallet for deployment
- Basic understanding of Clarity smart contracts

### Local Development

1. Clone the repository:
```bash
git clone <repository-url>
cd inventorium
```

2. Initialize Clarinet project:
```bash
clarinet new inventorium
```

3. Add the contract to `contracts/inventorium.clar`

4. Test the contract:
```bash
clarinet test
```

### Deployment

1. Deploy to testnet:
```bash
clarinet deploy --testnet
```

2. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Usage

### For Suppliers

#### Register a New Item
```clarity
(contract-call? .inventorium register-item "Electronics/Smartphone" u100)
```

#### Reserve Stock
```clarity
(contract-call? .inventorium reserve-stock u1 u10)
```

#### Grant Access to Worker
```clarity
(contract-call? .inventorium grant-access u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u5)
```

#### Discontinue an Item
```clarity
(contract-call? .inventorium discontinue-item u1)
```

### For Workers

#### Check Access Rights
```clarity
(contract-call? .inventorium get-access-rights u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Reserve Stock (with permission)
```clarity
(contract-call? .inventorium reserve-stock u1 u3)
```

### For Warehouse Owner

#### Close Warehouse
```clarity
(contract-call? .inventorium close-warehouse)
```

#### Open Warehouse
```clarity
(contract-call? .inventorium open-warehouse)
```

## API Reference

### Read-Only Functions

#### `get-item (item-id uint)`
Returns detailed information about a specific item.

**Returns**: `(optional { supplier: principal, item-type: (string-ascii 64), stock-quantity: uint, reserved-quantity: uint, registered-at: uint, available: bool })`

#### `get-supplier-stats (supplier principal)`
Returns statistics for a specific supplier.

**Returns**: `{ item-count: uint, total-stock: uint }`

#### `get-total-items`
Returns the total number of items registered in the system.

**Returns**: `uint`

#### `is-warehouse-closed`
Returns whether the warehouse is currently closed.

**Returns**: `bool`

#### `get-access-rights (item-id uint) (worker principal)`
Returns access rights for a worker on a specific item.

**Returns**: `(optional { can-reserve: bool, reserve-limit: uint })`

#### `is-warehouse-owner (user principal)`
Checks if a user is the warehouse owner.

**Returns**: `bool`

### Public Functions

#### `register-item (item-type (string-ascii 64)) (stock-quantity uint)`
Register a new item in the inventory.

**Parameters**:
- `item-type`: Description of the item (max 64 characters)
- `stock-quantity`: Initial stock quantity

**Returns**: `(response uint uint)` - Item ID on success

#### `reserve-stock (item-id uint) (reserve-quantity uint)`
Reserve a quantity of stock for an item.

**Parameters**:
- `item-id`: ID of the item to reserve
- `reserve-quantity`: Quantity to reserve

**Returns**: `(response bool uint)`

#### `grant-access (item-id uint) (worker principal) (reserve-limit uint)`
Grant reservation access to a worker for a specific item.

**Parameters**:
- `item-id`: ID of the item
- `worker`: Principal of the worker
- `reserve-limit`: Maximum quantity the worker can reserve

**Returns**: `(response bool uint)`

#### `revoke-access (item-id uint) (worker principal)`
Revoke a worker's access to an item.

**Parameters**:
- `item-id`: ID of the item
- `worker`: Principal of the worker

**Returns**: `(response bool uint)`

#### `discontinue-item (item-id uint)`
Mark an item as discontinued (no longer available for new reservations).

**Parameters**:
- `item-id`: ID of the item to discontinue

**Returns**: `(response bool uint)`

#### `close-warehouse`
Close the entire warehouse (owner only).

**Returns**: `(response bool uint)`

#### `open-warehouse`
Open the warehouse for operations (owner only).

**Returns**: `(response bool uint)`

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action restricted to warehouse owner |
| u101 | `err-item-missing` | Item does not exist |
| u102 | `err-insufficient-stock` | Not enough stock available |
| u103 | `err-invalid-quantity` | Invalid quantity (must be > 0) |
| u104 | `err-item-exists` | Item already exists |
| u105 | `err-permission-denied` | Insufficient permissions |
| u106 | N/A | Warehouse is closed |
| u107 | N/A | Item type exceeds 64 characters |
| u108 | N/A | Item is not available |

## Security Considerations

### Access Control
- Only suppliers can modify their own items
- Warehouse owner has global control but cannot modify individual items
- Workers have limited, supplier-granted permissions

### Data Integrity
- All stock movements are recorded immutably on-chain
- Reserved quantities cannot exceed total stock
- Items can be discontinued but not deleted (preserves history)

### Best Practices
- Regularly audit access permissions
- Monitor for unusual reservation patterns
- Keep item descriptions clear and standardized
- Implement off-chain monitoring for large-scale operations

## Workflow Examples

### Typical Supplier Workflow
1. Register items with `register-item`
2. Grant access to warehouse workers with `grant-access`
3. Monitor reservations through read-only functions
4. Discontinue items when no longer available

### Typical Worker Workflow
1. Check access rights with `get-access-rights`
2. Reserve stock within granted limits using `reserve-stock`
3. Process orders based on reservations

### Warehouse Management Workflow
1. Monitor overall warehouse status
2. Open/close warehouse as needed for maintenance
3. Review supplier statistics for planning

## Integration Examples

### Web3 Frontend Integration
```javascript
// Connect to Stacks wallet
const wallet = new StacksWallet();

// Register new item
const registerItem = async (itemType, quantity) => {
  const txOptions = {
    contractAddress: 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7',
    contractName: 'inventorium',
    functionName: 'register-item',
    functionArgs: [stringAsciiCV(itemType), uintCV(quantity)],
    senderKey: wallet.privateKey,
  };
  
  return await makeContractCall(txOptions);
};
```

### API Backend Integration
```python
# Python example using stacks-py
from stacks import StacksClient

client = StacksClient('https://stacks-node-api.mainnet.stacks.co')

# Check item details
def get_item_info(item_id):
    return client.call_read_only_function(
        contract_address='SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7',
        contract_name='inventorium',
        function_name='get-item',
        function_args=[item_id]
    )
```

## Contributing

We welcome contributions to improve Inventorium! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests
4. Submit a pull request

### Development Setup
```bash
git clone <your-fork>
cd inventorium
clarinet install
clarinet test
```

### Testing Guidelines
- Write unit tests for all new functions
- Test error conditions thoroughly
- Include integration tests for complex workflows