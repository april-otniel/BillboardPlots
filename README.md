# BillboardPlots

A decentralized smart contract platform for managing virtual billboard advertising spaces on the Stacks blockchain. BillboardPlots enables users to create, own, and monetize high-visibility virtual advertising plots through programmatic ad placement.

## Overview

BillboardPlots provides a marketplace for virtual advertising space where plot owners can create billboard locations with custom dimensions, visibility scores, and pricing. Advertisers can purchase time-based ad campaigns on these plots, with all transactions secured by smart contracts on the Stacks blockchain.

## Features

- **Plot Creation**: Create custom billboard plots with configurable dimensions, locations, and pricing
- **Dynamic Pricing**: Plot owners set their own price-per-block rates for advertising space
- **Time-Based Leasing**: Advertisers purchase ad space for specific block durations
- **Revenue Tracking**: Automatic tracking of earnings per plot with withdrawal capabilities
- **Ownership Transfer**: Transfer plot ownership to other principals
- **Plot Management**: Activate/deactivate plots to control availability
- **Active Ad Protection**: Prevents conflicts by blocking new ads while campaigns are running
- **Visibility Scoring**: Custom visibility metrics for premium placement pricing
- **Platform Fees**: Configurable platform fee structure (default 5%, max 20%)
- **Content URIs**: Support for decentralized content storage via URI references

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Smart Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Architecture

The BillboardPlots contract utilizes four primary data structures:

1. **plots**: Registry of all billboard plots with metadata
2. **plot-ads**: Current advertising campaigns on each plot
3. **plot-earnings**: Revenue tracking for plot owners
4. **user-plots**: Mapping of users to their owned plots

### Key Constants

- **err-owner-only** (u100): Contract owner only operation
- **err-not-found** (u101): Plot or resource not found
- **err-unauthorized** (u102): Unauthorized access attempt
- **err-already-exists** (u103): Resource already exists
- **err-invalid-price** (u104): Invalid price parameter
- **err-insufficient-funds** (u105): Insufficient funds for transaction
- **err-plot-occupied** (u106): Plot has active advertisement
- **err-invalid-dimensions** (u107): Invalid plot dimensions
- **err-lease-expired** (u108): Advertising lease has expired
- **err-lease-active** (u109): Active lease prevents operation

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Stacks CLI](https://docs.stacks.co/docs/nodes-and-miners/stacks-node-configuration) (optional)
- Node.js and npm (for testing and deployment scripts)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BillboardPlots
```

2. Navigate to the contract directory:
```bash
cd BillboardPlots_contract
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run the test suite:
```bash
clarinet test
```

5. Start a local development environment:
```bash
clarinet console
```

## Usage Examples

### Creating a Billboard Plot

```clarity
;; Create a 1920x1080 plot at Times Square location
;; Price: 100 microSTX per block
;; Visibility score: 95
(contract-call? .BillboardPlots create-plot
    u1920
    u1080
    "Times Square"
    u100
    u95)
```

### Purchasing Ad Space

```clarity
;; Purchase 1000 blocks of ad space on plot #1
;; Content stored at specified URI
(contract-call? .BillboardPlots purchase-ad-space
    u1
    "ipfs://QmX123..."
    u1000)
```

### Updating Plot Pricing

```clarity
;; Update plot #1 price to 150 microSTX per block
(contract-call? .BillboardPlots update-plot-price
    u1
    u150)
```

### Transferring Plot Ownership

```clarity
;; Transfer plot #1 to a new owner
(contract-call? .BillboardPlots transfer-plot
    u1
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Checking Plot Information

```clarity
;; Get plot details
(contract-call? .BillboardPlots get-plot u1)

;; Get current ad on plot
(contract-call? .BillboardPlots get-plot-ad u1)

;; Get plot earnings
(contract-call? .BillboardPlots get-plot-earnings u1)

;; Check if plot has active ad
(contract-call? .BillboardPlots has-active-ad u1)

;; Calculate ad cost for duration
(contract-call? .BillboardPlots calculate-ad-cost u1 u500)
```

## Contract Functions Documentation

### Public Functions

#### create-plot
```clarity
(define-public (create-plot
    (width uint)
    (height uint)
    (location (string-ascii 100))
    (price-per-block uint)
    (visibility-score uint)))
```
Creates a new billboard plot with specified dimensions and pricing.

**Parameters:**
- `width`: Plot width in pixels
- `height`: Plot height in pixels
- `location`: ASCII string describing plot location (max 100 chars)
- `price-per-block`: Price in microSTX per block
- `visibility-score`: Visibility rating (used for discovery/ranking)

**Returns:** `(ok plot-id)` or error

**Errors:**
- `err-invalid-dimensions`: Width or height is zero
- `err-invalid-price`: Price per block is zero

---

#### purchase-ad-space
```clarity
(define-public (purchase-ad-space
    (plot-id uint)
    (content-uri (string-ascii 256))
    (duration-blocks uint)))
```
Purchases advertising space on a plot for specified duration.

**Parameters:**
- `plot-id`: Target plot identifier
- `content-uri`: URI pointing to ad content (max 256 chars)
- `duration-blocks`: Campaign duration in blocks

**Returns:** `(ok true)` or error

**Errors:**
- `err-not-found`: Plot does not exist or is inactive
- `err-plot-occupied`: Plot has active advertisement

**Payment:** Automatically transfers `(price-per-block * duration-blocks)` STX from advertiser to plot owner

---

#### update-plot-price
```clarity
(define-public (update-plot-price
    (plot-id uint)
    (new-price-per-block uint)))
```
Updates the price per block for a plot. Owner only.

**Parameters:**
- `plot-id`: Plot to update
- `new-price-per-block`: New price in microSTX

**Returns:** `(ok true)` or error

**Errors:**
- `err-not-found`: Plot does not exist
- `err-unauthorized`: Caller is not plot owner
- `err-invalid-price`: New price is zero

---

#### transfer-plot
```clarity
(define-public (transfer-plot
    (plot-id uint)
    (new-owner principal)))
```
Transfers plot ownership to another principal. Cannot transfer plots with active ads.

**Parameters:**
- `plot-id`: Plot to transfer
- `new-owner`: Principal address of new owner

**Returns:** `(ok true)` or error

**Errors:**
- `err-not-found`: Plot does not exist
- `err-unauthorized`: Caller is not plot owner
- `err-lease-active`: Plot has active advertisement

---

#### deactivate-plot
```clarity
(define-public (deactivate-plot (plot-id uint)))
```
Deactivates a plot, preventing new ad purchases. Owner only.

**Parameters:**
- `plot-id`: Plot to deactivate

**Returns:** `(ok true)` or error

**Errors:**
- `err-not-found`: Plot does not exist
- `err-unauthorized`: Caller is not plot owner
- `err-lease-active`: Plot has active advertisement

---

#### reactivate-plot
```clarity
(define-public (reactivate-plot (plot-id uint)))
```
Reactivates a previously deactivated plot. Owner only.

**Parameters:**
- `plot-id`: Plot to reactivate

**Returns:** `(ok true)` or error

**Errors:**
- `err-not-found`: Plot does not exist
- `err-unauthorized`: Caller is not plot owner

---

#### update-platform-fee
```clarity
(define-public (update-platform-fee (new-fee-percentage uint)))
```
Updates the platform fee percentage. Contract owner only.

**Parameters:**
- `new-fee-percentage`: New fee percentage (0-20)

**Returns:** `(ok true)` or error

**Errors:**
- `err-owner-only`: Caller is not contract owner
- `err-invalid-price`: Fee exceeds 20%

---

### Read-Only Functions

#### get-plot
```clarity
(define-read-only (get-plot (plot-id uint)))
```
Returns plot details including owner, dimensions, location, pricing, and status.

**Returns:** `(optional plot-data)` or `none`

---

#### get-plot-ad
```clarity
(define-read-only (get-plot-ad (plot-id uint)))
```
Returns current ad campaign details for a plot.

**Returns:** `(optional ad-data)` or `none`

---

#### get-plot-earnings
```clarity
(define-read-only (get-plot-earnings (plot-id uint)))
```
Returns earnings data including total earned and withdrawn amounts.

**Returns:** `(optional earnings-data)` or `none`

---

#### is-plot-owner
```clarity
(define-read-only (is-plot-owner (owner principal) (plot-id uint)))
```
Checks if a principal owns a specific plot.

**Returns:** `bool`

---

#### get-total-plots
```clarity
(define-read-only (get-total-plots))
```
Returns the total number of plots created.

**Returns:** `uint`

---

#### get-platform-fee
```clarity
(define-read-only (get-platform-fee))
```
Returns the current platform fee percentage.

**Returns:** `uint`

---

#### has-active-ad
```clarity
(define-read-only (has-active-ad (plot-id uint)))
```
Checks if a plot currently has an active advertisement.

**Returns:** `bool`

---

#### get-ad-time-remaining
```clarity
(define-read-only (get-ad-time-remaining (plot-id uint)))
```
Returns the number of blocks remaining for the current ad campaign.

**Returns:** `(ok uint)` or `err-not-found`

---

#### calculate-ad-cost
```clarity
(define-read-only (calculate-ad-cost (plot-id uint) (duration-blocks uint)))
```
Calculates the total cost for an ad campaign of specified duration.

**Returns:** `(ok uint)` or `err-not-found`

---

## Deployment Guide

### Testnet Deployment

1. Configure your Testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --network testnet
```

3. Verify deployment:
```bash
clarinet deployments status --network testnet
```

### Mainnet Deployment

1. Update `settings/Mainnet.toml` with production configuration

2. Ensure you have sufficient STX for deployment fees

3. Deploy to Mainnet:
```bash
clarinet deployments apply --network mainnet
```

4. Verify contract deployment on Stacks Explorer

### Post-Deployment

After deployment, note the contract address and update any frontend or integration code with the production contract identifier:
```
<deployer-address>.BillboardPlots
```

## Security Notes

### Ownership Verification
All plot management functions verify ownership before allowing modifications. Ensure you maintain secure control of private keys for plot owner accounts.

### Active Ad Protection
The contract prevents plot transfers and deactivation while ads are running. This protects advertiser investments and ensures campaign completion.

### Payment Flow
- Ad purchases transfer STX directly from advertiser to plot owner
- Platform fees are calculated but currently remain with the plot owner in this version
- All transfers use the native `stx-transfer?` function for security

### Price Validation
- Plot prices must be greater than zero
- Platform fees are capped at 20% maximum
- All dimensions must be positive integers

### Block-Based Timing
Ad campaigns are measured in Stacks blocks rather than real-time. Average block time on Stacks is approximately 10 minutes. Plan campaigns accordingly:
- 144 blocks = ~1 day
- 1,008 blocks = ~1 week
- 4,320 blocks = ~30 days

### Known Considerations

1. **No Withdrawal Function**: The current contract transfers payments directly to plot owners. There is no separate withdrawal mechanism, which simplifies the payment flow but means earnings are immediately available.

2. **Platform Fee Collection**: Platform fees are calculated but not separately collected in the current implementation. Consider implementing a fee collection mechanism for production use.

3. **Content Moderation**: The contract does not validate or moderate content URIs. Implement off-chain content policies and moderation systems.

4. **Plot Uniqueness**: There are no restrictions on creating multiple plots with the same location string. Implement discovery and uniqueness logic in your application layer.

5. **No Refunds**: Ad purchases are final. Advertisers should verify plot details before purchasing space.

## Development

### Project Structure
```
BillboardPlots/
├── BillboardPlots_contract/
│   ├── contracts/
│   │   └── BillboardPlots.clar
│   ├── settings/
│   │   ├── Devnet.toml
│   │   ├── Testnet.toml
│   │   └── Mainnet.toml
│   └── Clarinet.toml
└── README.md
```

### Testing

Run the test suite:
```bash
cd BillboardPlots_contract
clarinet test
```

### Local Development

Start a local Clarinet console:
```bash
clarinet console
```

Within the console, interact with the contract:
```clarity
(contract-call? .BillboardPlots create-plot u1920 u1080 "Test Location" u100 u90)
(contract-call? .BillboardPlots get-total-plots)
```

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

This project's license should be specified by the repository owner.

## Support

For questions, issues, or feature requests, please open an issue in the repository.

## Roadmap

Potential future enhancements:
- Multi-signature plot ownership
- Automated content delivery network integration
- Auction-based pricing for premium plots
- Analytics and impression tracking
- Revenue sharing mechanisms
- Plot bundling and packages
- Integration with decentralized identity systems
- Support for NFT-based plot ownership
