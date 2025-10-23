# GrantChain

A decentralized grant management system built on Stacks blockchain that enables transparent grant distribution with community oversight, milestone-based fund releases, and democratic voting mechanisms.

## Overview

GrantChain is a comprehensive grant distribution framework that facilitates community-driven funding decisions. The platform allows community members to propose grants, participate in democratic voting processes, and ensures transparent fund distribution through milestone-based releases. Built using Clarity smart contracts on the Stacks blockchain, GrantChain provides a secure and auditable system for managing grant allocations.

## Features

### Core Functionality

- **Grant Proposal System**: Community members can create detailed grant proposals with title, description, recipient, total amount, and milestone structure
- **Democratic Voting**: Community-based voting mechanism with configurable approval thresholds and voting periods
- **Milestone-Based Distribution**: Funds are released incrementally as project milestones are completed and approved
- **Transparent Fund Management**: All transactions and fund movements are recorded on-chain for full transparency
- **Community Governance**: Active community members control grant approval through democratic voting
- **Multi-Stage Grant Lifecycle**: Comprehensive workflow from proposal through completion

### Grant Lifecycle States

1. **Proposed**: Initial grant submission awaiting review
2. **Voting**: Active voting period for community members
3. **Approved**: Grant passed community vote and awaiting funding
4. **Active**: Grant is funded and in progress with milestone releases
5. **Completed**: All milestones completed and funds distributed
6. **Rejected**: Grant failed to meet approval threshold
7. **Cancelled**: Grant terminated by contract owner

### Security Features

- Owner-controlled administrative functions
- Community member verification for voting rights
- Double-vote prevention mechanisms
- Status validation for state transitions
- Fund balance verification before releases
- Milestone completion tracking

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Smart Contract Language**: Clarity 3
- **Epoch**: Latest

### Contract Parameters

- **Voting Period**: 1,008 blocks (~1 week)
- **Approval Threshold**: 66% of votes must be in favor
- **Maximum Title Length**: 100 ASCII characters
- **Maximum Description Length**: 500 UTF-8 characters
- **Maximum Milestone Description**: 200 UTF-8 characters

### Data Structures

#### Grant Structure
```clarity
{
  title: (string-ascii 100),
  description: (string-utf8 500),
  recipient: principal,
  total-amount: uint,
  amount-released: uint,
  status: uint,
  created-at: uint,
  voting-ends-at: uint,
  votes-for: uint,
  votes-against: uint,
  total-voters: uint,
  milestones-completed: uint,
  total-milestones: uint
}
```

#### Community Member Structure
```clarity
{
  is-active: bool,
  votes-cast: uint,
  joined-at: uint
}
```

#### Milestone Structure
```clarity
{
  description: (string-utf8 200),
  amount: uint,
  is-completed: bool,
  completed-at: (optional uint),
  approved-by: (optional principal)
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup Instructions

1. Clone the repository:
```bash
git clone <repository-url>
cd GrantChain
```

2. Navigate to the contract directory:
```bash
cd GrantChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Creating a Grant Proposal

Community members can propose new grants:

```clarity
(contract-call? .GrantChain create-grant
  "Community Development Fund"
  u"Funding for building a community center and educational programs"
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u10000000000  ;; 10,000 STX in microSTX
  u5            ;; 5 milestones
)
```

### Starting a Vote

Contract owner initiates voting period:

```clarity
(contract-call? .GrantChain start-voting u1)
```

### Casting a Vote

Community members vote on proposals:

```clarity
;; Vote in favor
(contract-call? .GrantChain vote-on-grant u1 true)

;; Vote against
(contract-call? .GrantChain vote-on-grant u1 false)
```

### Finalizing Voting Results

After voting period ends:

```clarity
(contract-call? .GrantChain finalize-voting u1)
```

### Funding a Grant

Anyone can contribute to approved grants:

```clarity
(contract-call? .GrantChain fund-grant u1 u5000000000)  ;; 5,000 STX
```

### Adding Milestones

Grant recipients define project milestones:

```clarity
(contract-call? .GrantChain add-milestone
  u1                                        ;; grant-id
  u1                                        ;; milestone-id
  u"Phase 1: Planning and Design"
  u2000000000                               ;; 2,000 STX
)
```

### Completing Milestones

Contract owner approves milestone completion and releases funds:

```clarity
(contract-call? .GrantChain complete-milestone u1 u1)
```

### Reading Grant Information

Query grant details:

```clarity
;; Get full grant details
(contract-call? .GrantChain get-grant u1)

;; Get voting results
(contract-call? .GrantChain get-voting-result u1)

;; Check grant pool balance
(contract-call? .GrantChain get-grant-pool-balance u1)

;; Get milestone details
(contract-call? .GrantChain get-milestone u1 u1)
```

## Contract Functions Documentation

### Administrative Functions (Owner Only)

#### add-community-member
```clarity
(define-public (add-community-member (member principal)))
```
Adds a new community member with voting rights.

**Parameters:**
- `member`: Principal address of the new community member

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only`: Caller is not the contract owner
- `err-already-exists`: Member already exists

---

#### remove-community-member
```clarity
(define-public (remove-community-member (member principal)))
```
Deactivates a community member, revoking voting rights.

**Parameters:**
- `member`: Principal address to deactivate

**Returns:** `(ok true)` on success

---

#### start-voting
```clarity
(define-public (start-voting (grant-id uint)))
```
Initiates voting period for a proposed grant.

**Parameters:**
- `grant-id`: ID of the grant to start voting on

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only`: Caller is not the contract owner
- `err-not-found`: Grant does not exist
- `err-invalid-status`: Grant is not in proposed status

---

#### finalize-voting
```clarity
(define-public (finalize-voting (grant-id uint)))
```
Closes voting and determines grant approval status.

**Parameters:**
- `grant-id`: ID of the grant to finalize

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only`: Caller is not the contract owner
- `err-invalid-status`: Grant is not in voting status
- `err-voting-active`: Voting period has not ended

---

#### complete-milestone
```clarity
(define-public (complete-milestone (grant-id uint) (milestone-id uint)))
```
Approves milestone completion and releases associated funds to recipient.

**Parameters:**
- `grant-id`: ID of the grant
- `milestone-id`: ID of the milestone to complete

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only`: Caller is not the contract owner
- `err-not-found`: Grant or milestone does not exist
- `err-invalid-status`: Grant is not active
- `err-already-exists`: Milestone already completed
- `err-insufficient-funds`: Insufficient funds in grant pool

---

#### cancel-grant
```clarity
(define-public (cancel-grant (grant-id uint)))
```
Cancels a grant in proposed, voting, or approved status.

**Parameters:**
- `grant-id`: ID of the grant to cancel

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only`: Caller is not the contract owner
- `err-invalid-status`: Grant cannot be cancelled in current status

---

### Community Functions

#### create-grant
```clarity
(define-public (create-grant
  (title (string-ascii 100))
  (description (string-utf8 500))
  (recipient principal)
  (total-amount uint)
  (total-milestones uint)))
```
Creates a new grant proposal.

**Parameters:**
- `title`: Grant title (max 100 characters)
- `description`: Detailed description (max 500 characters)
- `recipient`: Principal address to receive funds
- `total-amount`: Total funding amount in microSTX
- `total-milestones`: Number of milestones

**Returns:** `(ok grant-id)` with new grant ID

**Errors:**
- `err-unauthorized`: Caller is not a community member
- `err-invalid-amount`: Amount or milestones is zero

---

#### vote-on-grant
```clarity
(define-public (vote-on-grant (grant-id uint) (vote-for bool)))
```
Cast a vote on an active grant proposal.

**Parameters:**
- `grant-id`: ID of the grant to vote on
- `vote-for`: true for approval, false for rejection

**Returns:** `(ok true)` on success

**Errors:**
- `err-unauthorized`: Caller is not an active community member
- `err-not-found`: Grant does not exist
- `err-voting-closed`: Voting period has ended or not started
- `err-already-voted`: Caller has already voted on this grant

---

#### fund-grant
```clarity
(define-public (fund-grant (grant-id uint) (amount uint)))
```
Contribute STX to an approved grant. Grant becomes active when fully funded.

**Parameters:**
- `grant-id`: ID of the grant to fund
- `amount`: Amount to contribute in microSTX

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found`: Grant does not exist
- `err-not-approved`: Grant is not in approved status
- `err-invalid-amount`: Amount is zero

---

#### add-milestone
```clarity
(define-public (add-milestone
  (grant-id uint)
  (milestone-id uint)
  (description (string-utf8 200))
  (amount uint)))
```
Grant recipient adds milestone definitions.

**Parameters:**
- `grant-id`: ID of the grant
- `milestone-id`: Unique milestone identifier
- `description`: Milestone description (max 200 characters)
- `amount`: Funding amount for this milestone in microSTX

**Returns:** `(ok true)` on success

**Errors:**
- `err-unauthorized`: Caller is not the grant recipient
- `err-not-found`: Grant does not exist
- `err-already-exists`: Milestone ID already used

---

### Read-Only Functions

#### get-grant
```clarity
(define-read-only (get-grant (grant-id uint)))
```
Retrieves complete grant information.

**Returns:** Grant data or none

---

#### get-milestone
```clarity
(define-read-only (get-milestone (grant-id uint) (milestone-id uint)))
```
Retrieves milestone details.

**Returns:** Milestone data or none

---

#### get-vote
```clarity
(define-read-only (get-vote (grant-id uint) (voter principal)))
```
Retrieves vote information for a specific voter.

**Returns:** Vote data or none

---

#### is-community-member
```clarity
(define-read-only (is-community-member (member principal)))
```
Checks if an address is an active community member.

**Returns:** Boolean indicating membership status

---

#### get-community-member
```clarity
(define-read-only (get-community-member (member principal)))
```
Retrieves community member details.

**Returns:** Member data or none

---

#### get-grant-pool-balance
```clarity
(define-read-only (get-grant-pool-balance (grant-id uint)))
```
Returns current balance in grant's fund pool.

**Returns:** Balance in microSTX

---

#### get-total-grants-funded
```clarity
(define-read-only (get-total-grants-funded))
```
Returns total number of grants that reached active status.

**Returns:** Count of funded grants

---

#### get-total-amount-distributed
```clarity
(define-read-only (get-total-amount-distributed))
```
Returns cumulative amount distributed across all grants.

**Returns:** Total amount in microSTX

---

#### get-voting-result
```clarity
(define-read-only (get-voting-result (grant-id uint)))
```
Calculates voting statistics and approval status.

**Returns:** Object containing:
- `votes-for`: Number of approval votes
- `votes-against`: Number of rejection votes
- `total-votes`: Total votes cast
- `approval-percentage`: Percentage of approval votes
- `is-approved`: Boolean indicating if threshold met

---

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with contract:
```clarity
;; Add yourself as community member
(contract-call? .GrantChain add-community-member tx-sender)

;; Create a test grant
(contract-call? .GrantChain create-grant
  "Test Grant"
  u"Testing grant functionality"
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u1000000
  u3)
```

### Testnet Deployment

1. Configure testnet settings in `GrantChain_contract/settings/Testnet.toml`

2. Deploy contract:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p testnet
```

3. Verify deployment:
```bash
clarinet deployments check -p testnet
```

### Mainnet Deployment

1. Review and update mainnet configuration in `GrantChain_contract/settings/Mainnet.toml`

2. Perform security audit of contract code

3. Test all functions thoroughly on testnet

4. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p mainnet
```

5. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

## Security Notes

### Best Practices

1. **Owner Key Management**: The contract owner has significant privileges. Secure the owner private key using hardware wallets or multi-signature solutions.

2. **Community Member Vetting**: Carefully vet community members before granting voting rights to prevent sybil attacks.

3. **Milestone Verification**: Verify milestone completion claims before approving to ensure grant recipients fulfill obligations.

4. **Fund Pool Monitoring**: Regularly monitor grant pool balances to ensure proper fund management.

5. **Voting Period**: The 1-week voting period provides sufficient time for community participation while preventing indefinite delays.

### Known Limitations

1. **Centralized Owner Functions**: Critical functions require owner approval, creating a single point of control. Consider implementing multi-signature or DAO governance for production use.

2. **No Refund Mechanism**: The contract does not include automatic refunds for rejected or cancelled grants. Additional logic may be needed for specific use cases.

3. **Fixed Voting Threshold**: The 66% approval threshold is hardcoded. Future versions could implement dynamic thresholds.

4. **No Vote Weighting**: All community members have equal voting power regardless of stake or reputation.

5. **Milestone Amount Flexibility**: Milestone amounts are set by recipients and not automatically validated against total grant amount.

### Audit Recommendations

Before mainnet deployment, conduct a professional security audit focusing on:

- Re-entrancy vulnerabilities
- Integer overflow/underflow protection (Clarity provides built-in protection)
- Authorization logic verification
- State machine transition validation
- Fund custody and transfer mechanisms
- Timestamp manipulation risks

### Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Caller is not the contract owner |
| u101 | err-not-found | Resource does not exist |
| u102 | err-unauthorized | Caller lacks required permissions |
| u103 | err-already-exists | Resource already exists |
| u104 | err-invalid-amount | Invalid or zero amount provided |
| u105 | err-invalid-status | Operation not allowed in current status |
| u106 | err-already-voted | User has already cast a vote |
| u107 | err-insufficient-funds | Insufficient funds in grant pool |
| u108 | err-voting-closed | Voting period has ended |
| u109 | err-voting-active | Voting period still active |
| u110 | err-not-approved | Grant not approved for operation |
| u111 | err-milestone-incomplete | Milestone not completed |

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

This project is licensed under the MIT License. See LICENSE file for details.

## Support

For questions, issues, or contributions:
- Open an issue on GitHub
- Review existing documentation
- Check Stacks and Clarity resources at [docs.stacks.co](https://docs.stacks.co)

## Additional Resources

- [Clarity Language Reference](https://docs.stacks.co/docs/clarity/)
- [Stacks Blockchain Documentation](https://docs.stacks.co/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [Hiro Platform](https://www.hiro.so/)
