# Skill Badge Collector Smart Contract

A decentralized platform for issuing, collecting, and verifying skill badges on the Stacks blockchain using Clarity smart contracts.

## Overview

The Skill Badge Collector enables organizations and individuals to create verifiable digital credentials (badges) that represent skills, achievements, or competencies. Users can collect badges, organize them into collections, and build a reputation score based on their accomplishments.

## Features

### 🏆 Badge Management
- **Create Badges**: Issuers can create custom badges with names, descriptions, and categories
- **Award Badges**: Issue badges to users with verification URLs for proof
- **Revoke Badges**: Remove badges from users when necessary
- **Badge Status Control**: Activate or deactivate badges to control issuance

### 👥 Issuer System
- **Issuer Registration**: Register as an official badge issuer
- **Verification System**: Contract owner can verify trusted issuers
- **Issuer Statistics**: Track total badges issued per issuer

### 📚 Collection System
- **Create Collections**: Organize badges into named, themed collections
- **Add Badges**: Group related badges together for easy management
- **Track Progress**: Monitor badge count per collection

### 📊 User Statistics & Reputation
- **Badge Count**: Track total badges earned
- **Collection Count**: Monitor number of collections created
- **Reputation Score**: Earn +10 points per badge awarded (gamification)

## Contract Functions

### Public Functions

#### Issuer Functions
```clarity
(register-issuer (name (string-ascii 50)))
```
Register as a badge issuer with a display name.

```clarity
(create-badge (name (string-ascii 50)) (description (string-ascii 200)) (category (string-ascii 30)))
```
Create a new badge type. Returns the badge ID.

```clarity
(award-badge (recipient principal) (badge-id uint) (verification-url (string-ascii 100)))
```
Award a badge to a user with verification proof.

```clarity
(revoke-badge (user principal) (badge-id uint))
```
Revoke a previously awarded badge.

```clarity
(deactivate-badge (badge-id uint))
(reactivate-badge (badge-id uint))
```
Toggle badge active status.

#### User Functions
```clarity
(create-collection (name (string-ascii 50)) (description (string-ascii 150)))
```
Create a new badge collection. Returns collection ID.

```clarity
(add-badge-to-collection (collection-id uint) (badge-id uint))
```
Add an owned badge to a collection.

#### Admin Functions
```clarity
(verify-issuer (issuer principal))
```
Contract owner can verify trusted issuers (adds credibility).

### Read-Only Functions

```clarity
(get-badge (badge-id uint))
```
Retrieve badge details including issuer, category, and total issued.

```clarity
(get-user-badge (user principal) (badge-id uint))
```
Get specific badge information for a user.

```clarity
(has-badge (user principal) (badge-id uint))
```
Check if a user has a specific non-revoked badge.

```clarity
(get-user-stats (user principal))
```
Get user's total badges, collections, and reputation score.

```clarity
(get-issuer-info (issuer principal))
```
Retrieve issuer information and verification status.

```clarity
(get-user-collection (user principal) (collection-id uint))
```
Get details about a user's collection.

```clarity
(is-badge-in-collection (collection-id uint) (badge-id uint))
```
Check if a badge is in a specific collection.

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | `err-owner-only` | Action restricted to contract owner |
| u101 | `err-not-found` | Requested resource doesn't exist |
| u102 | `err-already-exists` | Resource already exists |
| u103 | `err-unauthorized` | Caller lacks permission |
| u104 | `err-invalid-input` | Invalid input parameters |
| u105 | `err-already-claimed` | Badge already awarded to user |
| u106 | `err-not-issuer` | Caller is not the badge issuer |
| u107 | `err-badge-revoked` | Badge has been revoked |
| u108 | `err-invalid-principal` | Invalid principal address |

## Use Cases

### 1. **Educational Institutions**
Award badges for completed courses, certifications, or skill assessments.

### 2. **Professional Organizations**
Issue industry certifications and professional development credentials.

### 3. **Open Source Projects**
Recognize contributors with badges for different types of contributions.

### 4. **Online Learning Platforms**
Create verifiable proof of course completion and skill mastery.

### 5. **Gaming & Community**
Gamify achievements and milestones within communities.

## Security Features

- ✅ Only badge issuers can award their own badges
- ✅ Badges cannot be awarded twice to the same user
- ✅ Only issuers can revoke badges they created
- ✅ All inputs are validated before processing
- ✅ Principal addresses are verified to prevent self-operations
- ✅ Revoked badges are tracked and cannot be re-awarded

## Data Structures

### Badge Structure
```clarity
{
  name: string-ascii 50,
  description: string-ascii 200,
  issuer: principal,
  category: string-ascii 30,
  total-issued: uint,
  active: bool,
  created-at: uint
}
```

### User Badge Structure
```clarity
{
  awarded-at: uint,
  issuer: principal,
  verification-url: string-ascii 100,
  revoked: bool,
  collection-id: uint
}
```

## Deployment

1. Deploy the contract to Stacks blockchain
2. The deployer becomes the contract owner
3. Issuers must register before creating badges
4. Users can immediately start collecting badges

## Example Workflow

```
1. Organization registers as issuer
   → register-issuer "Tech Academy"

2. Create a badge
   → create-badge "Web3 Developer" "Completed Web3 course" "Development"
   → Returns: badge-id u1

3. Award badge to student
   → award-badge 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1 "https://cert.link/abc123"

4. Student creates collection
   → create-collection "My Certifications" "Professional badges"
   → Returns: collection-id u1

5. Add badge to collection
   → add-badge-to-collection u1 u1
```

## Limitations

- Maximum string lengths enforced (see function signatures)
- Badges cannot be transferred between users
- Collections are user-specific and cannot be shared
- Verification URLs are stored but not validated on-chain

## Future Enhancements

- Badge expiration dates
- Badge transfer/delegation functionality
- On-chain badge metadata with IPFS integration
- Badge staking and rewards
- Cross-collection badge requirements
- Issuer reputation system

