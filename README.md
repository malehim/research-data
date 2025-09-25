# Research Data Smart Contract

A comprehensive IP registry smart contract for scientific research data ownership and collaboration rights on the Stacks blockchain. This contract enables researchers to register their data, manage intellectual property rights, and facilitate secure collaboration with granular permission controls.

## Features

- **Research Data Registration**: Register scientific research data with metadata, ownership, and access controls
- **Intellectual Property Protection**: Secure ownership tracking with cryptographic data hashing
- **Collaborative Research**: Multi-level permission system for research collaboration
- **Access Control**: Granular permissions (read, write, admin) for different collaborators
- **Ownership Transfer**: Secure transfer of research data ownership between principals
- **Public/Private Data**: Control public visibility of research data
- **Indexing System**: Efficient lookup of research data by owner or collaborator

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5

### Data Structures

#### Research Registry Entry
```clarity
{
  title: (string-ascii 256),
  description: (string-ascii 1024),
  owner: principal,
  created-at: uint,
  updated-at: uint,
  hash: (string-ascii 64),
  metadata-uri: (optional (string-ascii 256)),
  is-public: bool
}
```

#### Collaboration Permission
```clarity
{
  permission-level: uint,
  granted-at: uint,
  granted-by: principal
}
```

### Permission Levels
- **None** (0): No access
- **Read** (1): View research data
- **Write** (2): Modify research metadata
- **Admin** (3): Full permissions including collaboration management

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for development tools)

### Setup
```bash
# Clone the repository
git clone <repository-url>
cd research-data

# Navigate to contract directory
cd research-data_contract

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Usage Examples

### Registering Research Data

```clarity
;; Register new research data
(contract-call? .research-data register-research-data
  "Machine Learning Model for Climate Prediction"
  "Advanced neural network model for predicting climate patterns based on historical data"
  "a1b2c3d4e5f6789012345678901234567890abcdef1234567890abcdef123456"
  (some "ipfs://QmXyz123...")
  false ;; private data
)
```

### Granting Collaboration Permissions

```clarity
;; Grant read permission to collaborator
(contract-call? .research-data grant-collaboration
  u1 ;; research-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 ;; collaborator principal
  u1 ;; read permission
)

;; Grant admin permission to collaborator
(contract-call? .research-data grant-collaboration
  u1 ;; research-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 ;; collaborator principal
  u3 ;; admin permission
)
```

### Retrieving Research Data

```clarity
;; Get research data by ID
(contract-call? .research-data get-research-data u1)

;; Get owned research data
(contract-call? .research-data get-owned-research tx-sender)

;; Get collaboration research data
(contract-call? .research-data get-collaboration-research tx-sender)
```

## Contract Functions Documentation

### Public Functions

#### `register-research-data`
Registers new research data in the registry.
- **Parameters**: title, description, data-hash, metadata-uri (optional), is-public
- **Returns**: Research ID (uint)
- **Access**: Any authenticated user

#### `grant-collaboration`
Grants collaboration permissions to another user.
- **Parameters**: research-id, collaborator principal, permission-level
- **Returns**: Success boolean
- **Access**: Research data owner only

#### `revoke-collaboration`
Revokes collaboration permissions from a user.
- **Parameters**: research-id, collaborator principal
- **Returns**: Success boolean
- **Access**: Research data owner only

#### `transfer-ownership`
Transfers ownership of research data to another principal.
- **Parameters**: research-id, new-owner principal
- **Returns**: Success boolean
- **Access**: Current owner only

#### `update-research-metadata`
Updates research data metadata and settings.
- **Parameters**: research-id, title, description, metadata-uri, is-public
- **Returns**: Success boolean
- **Access**: Owner or admin collaborators

### Read-Only Functions

#### `get-research-data`
Retrieves research data by ID (respects access permissions).
- **Parameters**: research-id
- **Returns**: Research data or unauthorized error

#### `get-collaboration`
Gets collaboration information for a specific research-collaborator pair.
- **Parameters**: research-id, collaborator principal
- **Returns**: Collaboration details or none

#### `get-owned-research`
Gets list of research IDs owned by a principal.
- **Parameters**: owner principal
- **Returns**: List of research IDs

#### `get-collaboration-research`
Gets list of research IDs where principal is a collaborator.
- **Parameters**: collaborator principal
- **Returns**: List of research IDs

#### Permission Check Functions
- `has-read-permission`: Check read access
- `has-write-permission`: Check write access
- `has-admin-permission`: Check admin access

## Deployment Guide

### Local Development
```bash
# Start local blockchain
clarinet console

# Deploy contract
::deploy_contracts

# Interact with contract
(contract-call? .research-data register-research-data "Test Research" "Description" "hash123" none true)
```

### Testnet Deployment
```bash
# Configure testnet settings in settings/Testnet.toml
clarinet deployment generate --testnet

# Deploy to testnet
clarinet deployment apply --testnet
```

### Mainnet Deployment
```bash
# Configure mainnet settings in settings/Mainnet.toml
clarinet deployment generate --mainnet

# Deploy to mainnet (requires STX tokens)
clarinet deployment apply --mainnet
```

## Security Notes

### Access Control
- Only research data owners can grant/revoke collaborations
- Only research data owners can transfer ownership
- Metadata updates require owner or admin permissions
- Public data is readable by anyone; private data requires explicit permissions

### Data Integrity
- Research data is identified by cryptographic hash
- Immutable ownership history through blockchain transactions
- Time-stamped creation and modification records

### Limitations
- Maximum 1000 research entries per owner/collaborator index
- String limits: titles (256 chars), descriptions (1024 chars), hashes (64 chars)
- List manipulation in revocation functions has simplified implementation

### Best Practices
- Use strong cryptographic hashes for data integrity
- Store large research data off-chain (IPFS) and reference via metadata-uri
- Regularly audit collaboration permissions
- Consider implementing additional validation for sensitive research domains

## Error Codes

- **100**: Owner only operation
- **101**: Research data not found
- **102**: Unauthorized access
- **103**: Already exists
- **104**: Invalid collaborator
- **105**: Invalid permission level
- **106**: Empty title not allowed
- **107**: Empty data hash not allowed
- **108**: Index capacity exceeded

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request

## License

This project is open source. Please refer to the repository license for usage terms.