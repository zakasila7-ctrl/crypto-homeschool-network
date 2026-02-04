A decentralized platform enabling parents to subscribe to token-gated educational curriculum content through blockchain technology. This system provides secure access control, subscription management, and curriculum content delivery for homeschooling families.

## Overview

The Crypto-Powered Homeschooling Curriculum Network allows curriculum creators to publish educational materials that parents can access through token-based subscriptions. The platform handles subscription tiers, content access permissions, renewal management, and provides transparency in content ratings and reviews.

## Core Features

### Subscription Management
- Multiple subscription tiers (monthly, quarterly, annual)
- Automatic access token minting upon subscription
- Subscription renewal tracking
- Grace period handling for expired subscriptions

### Content Access Control
- Token-gated curriculum content
- Grade-level content organization
- Subject-based content categorization
- Access verification through token ownership

### Curriculum Provider Management
- Provider registration and verification
- Content publishing capabilities
- Revenue tracking per provider
- Provider rating system

### Content Rating & Reviews
- Parent review submission
- Rating aggregation system
- Review visibility for community guidance

### Administrative Controls
- Contract owner management
- Emergency pause functionality
- Fee adjustment capabilities
- Provider verification system

## Smart Contract Architecture

### Data Structures

**Subscriptions**
- Subscriber principal address
- Tier level (1: monthly, 2: quarterly, 3: annual)
- Activation timestamp
- Expiration timestamp
- Active status flag

**Curriculum Content**
- Content ID
- Provider principal
- Subject matter
- Grade level
- Price per tier
- Active status

**Access Tokens**
- Token ID
- Owner principal
- Associated subscription ID
- Expiration timestamp

**Provider Profiles**
- Provider principal
- Verification status
- Total content published
- Total revenue earned
- Average rating

## Subscription Tiers

1. **Monthly Subscription**: 30-day access, base pricing
2. **Quarterly Subscription**: 90-day access, discounted rate
3. **Annual Subscription**: 365-day access, maximum savings

## Technical Details

- **Language**: Clarity
- **Blockchain**: Stacks
- **Token Standard**: Custom access tokens (non-transferable)
- **Access Control**: Principal-based ownership verification

## Usage Flow

1. **Provider Registration**: Curriculum creators register and get verified
2. **Content Publishing**: Providers publish curriculum content with pricing
3. **Parent Subscription**: Parents purchase subscription tier
4. **Token Issuance**: System mints access token to subscriber
5. **Content Access**: Token holders access curriculum materials
6. **Review & Rating**: Parents rate content after consumption
7. **Renewal Management**: Automated tracking of subscription expiration

## Security Features

- Non-transferable access tokens prevent unauthorized sharing
- Principal-based authentication
- Owner-only administrative functions
- Pausing mechanism for emergency situations
- Validated subscription status checks

## Development

### Prerequisites
- Clarinet CLI installed
- Node.js environment

### Setup
```bash
clarinet check
clarinet test
```

### Testing
All core functions are testable through Clarinet's testing framework.

## Configuration

Project configuration is managed through `Clarinet.toml` with network-specific settings in the `settings/` directory.

## License

MIT License - Educational purposes

## Support

Built for homeschooling families seeking quality, accessible educational content through decentralized technology.
