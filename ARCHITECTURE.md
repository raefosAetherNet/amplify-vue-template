# UAP/NHI Expert Social Network - Architecture

## Project Overview

A secure social network platform for subject matter experts to collaborate, share insights, and participate in tokenized discussions on UAP/NHI phenomena. The platform combines AWS Cognito authentication with a private blockchain for immutable timelines and a gas-like token economy.

## System Architecture

### 1. Authentication Layer (AWS Cognito)

**Purpose**: Secure identity verification and access control for subject matter experts

**Components**:
- User sign-up/sign-in via Cognito
- Multi-factor authentication (MFA)
- Role-based access control (RBAC)
- User attributes: expertise areas, credentials, verification status

**Implementation**:
- Cognito User Pool for authentication
- Cognito Identity Pool for AWS resource access
- JWT tokens for session management
- Custom user groups for expert tiers

### 2. Blockchain Layer (Private Blockchain)

**Purpose**: Immutable timeline ledger and tokenomics base layer

**Architecture**:
- Private Ethereum-compatible blockchain (Hyperledger Besu or similar)
- Smart contracts for timeline management
- Token contract (UAP Coin/UAPC)
- Daily coin distribution mechanism
- Activity cost registry

**Key Components**:
```
Chain State:
├── User Accounts (addresses, balances, staking)
├── Timeline Entries (immutable records, timestamps, hashes)
├── Activity Ledger (costs, gas prices, transaction history)
└── Governance (voting, parameter updates)
```

### 3. Timeline System

**Purpose**: Immutable, chronological record of expert discussions on UAP/NHI

**Features**:
- Create timeline entries (posts, observations, analyses)
- Link entries with references and citations
- Attach evidence/media (with IPFS backing)
- Merkle tree-based verification
- Threaded discussions with consensus mechanisms

**Data Structure**:
```
Timeline Entry {
  id: UUID
  author: address
  content: string
  timestamp: uint256
  previousHash: bytes32
  mediaHashes: IPFS[]
  references: Entry[]
  verifications: mapping(address => bool)
  cost: uint256 (coins required to post)
}
```

### 4. Tokenomics System

**Purpose**: Economic incentive structure with daily rewards and activity pricing

**Token Economics**:
- **Daily Coin Drops**: Every 24 hours, active users receive 1.0 UAPC (free gas)
- **Basic Activities**: Enable core functions (3-5 activities per 24h free allowance)
- **Premium Activities**: Post verification, consensus voting, media hosting (costs variable amount of UAPC)
- **Staking Mechanism**: Users can stake coins for reputation
- **Burn Mechanism**: Small % of transaction costs burned to control inflation

**Activity Costs**:
```
Post Entry (text): 0.1 UAPC (covered by daily drop)
Post Entry (media): 0.5 UAPC
Vote/Verify: 0.05 UAPC
Create Discussion: 0.2 UAPC
Boost Entry (visibility): 1.0 UAPC
Host Media (IPFS): 0.1 UAPC/month
```

### 5. Frontend Architecture (Vue.js)

**Structure**:
```
src/
├── components/
│   ├── Auth/
│   │   ├── LoginForm.vue
│   │   ├── SignupForm.vue
│   │   └── MFASetup.vue
│   ├── Timeline/
│   │   ├── TimelineView.vue
│   │   ├── EntryCard.vue
│   │   ├── EntryCreator.vue
│   │   └── VerificationPanel.vue
│   ├── Wallet/
│   │   ├── WalletBalance.vue
│   │   ├── TransactionHistory.vue
│   │   └── StakingPanel.vue
│   └── Profile/
│       ├── ExpertProfile.vue
│       ├── CredentialDisplay.vue
│       └── ReputationScore.vue
├── stores/
│   ├── auth.ts (Cognito integration)
│   ├── blockchain.ts (Chain interaction)
│   ├── timeline.ts (Timeline state)
│   └── wallet.ts (Token management)
├── services/
│   ├── cognito.ts
│   ├── blockchainProvider.ts
│   ├── timelineService.ts
│   ├── tokenomicsEngine.ts
│   └── ipfsClient.ts
└── utils/
    ├── web3Utils.ts
    ├── cryptoUtils.ts
    └── validators.ts
```

### 6. Backend Services (AWS Lambda + Amplify)

**Functions**:
- Daily coin drop scheduler (CloudWatch trigger)
- Timeline sync service
- Notification service
- Media processing (resize, transcode, upload to IPFS)
- Reputation calculation
- Compliance/moderation

### 7. Data Persistence

**Primary Storage**:
- Blockchain: Immutable timeline, transactions, state
- DynamoDB: Off-chain metadata, user profiles, activity cache
- IPFS: Media files, large documents

**Caching**:
- Redis: Transaction mempool, user balances (synced with blockchain)
- CloudFront: Media delivery

## Data Flow

### User Authentication Flow
```
1. User → Cognito Sign-in
2. Cognito → JWT token issued
3. Frontend → Store JWT, derive Ethereum address
4. Address → Query blockchain for wallet balance
5. Display user profile with coin balance
```

### Post Creation Flow
```
1. User fills entry form
2. Calculate cost based on content (text/media)
3. Check user balance
4. If sufficient: Sign transaction with user's blockchain wallet
5. Submit to blockchain node
6. Wait for confirmation
7. Index in DynamoDB for fast retrieval
8. Broadcast to timeline subscribers
```

### Daily Coin Drop Flow
```
1. CloudWatch trigger (daily at UTC 00:00)
2. Lambda fetches active users from Cognito
3. For each user:
   - Verify activity in last 7 days
   - Send 1.0 UAPC to user's wallet
   - Log distribution event
4. Emit notifications to users
5. Update DynamoDB cache
```

## Security Considerations

### Cognito
- MFA enabled for all users
- Session expiration: 15 minutes active, 30 days refresh
- Encrypted password storage with bcrypt
- Rate limiting on authentication attempts

### Blockchain
- Private chain accessible only via authorized nodes
- Transaction signing with user's private key (managed securely)
- Formal verification of smart contracts
- Multi-sig requirements for governance updates

### Frontend
- No private keys stored in localStorage (use secure wallet connect)
- HTTPS only, CORS restrictions
- CSP headers for XSS prevention
- Input validation and sanitization

### Data Privacy
- User PII encrypted in DynamoDB
- GDPR compliance for data retention
- Right to be forgotten on chain via state deletion
- Content encryption for sensitive discussions

## Deployment Strategy

### Development
- Local Ethereum testnet (Ganache)
- Mock Cognito (or AWS Cognito Dev Pool)
- Hot module reloading

### Staging
- Testnet blockchain (Goerli fork)
- Staging Cognito User Pool
- CloudFront + S3 for frontend
- RDS/DynamoDB in staging account

### Production
- Private blockchain network (3+ validator nodes)
- Cognito production pool with enterprise SSO option
- Multi-region deployment (primary + backup)
- DynamoDB Global Tables for replication
- WAF + API Gateway for protection

## Development Phases

### Phase 1: Foundation (Weeks 1-3)
- [ ] Amplify + Cognito setup
- [ ] Basic Vue.js scaffolding
- [ ] Local blockchain setup (Ganache)
- [ ] Smart contract development (Timeline, Token)
- [ ] Wallet connection UI

### Phase 2: Authentication & Authorization (Weeks 4-5)
- [ ] Cognito integration (sign-up, sign-in, MFA)
- [ ] Role-based access control
- [ ] Session management
- [ ] User profile creation

### Phase 3: Timeline & Blockchain (Weeks 6-9)
- [ ] Smart contract deployment
- [ ] Timeline entry creation
- [ ] Entry verification/voting system
- [ ] Media upload to IPFS
- [ ] Real-time updates via WebSocket

### Phase 4: Tokenomics Engine (Weeks 10-12)
- [ ] Daily coin drop scheduler
- [ ] Activity cost enforcement
- [ ] Balance checking middleware
- [ ] Transaction history UI
- [ ] Staking mechanics

### Phase 5: Advanced Features (Weeks 13-16)
- [ ] Reputation scoring algorithm
- [ ] Consensus mechanisms
- [ ] Discussion threading
- [ ] Analytics dashboard
- [ ] Search/filtering

### Phase 6: Deployment & Monitoring (Weeks 17-18)
- [ ] Production blockchain nodes
- [ ] CI/CD pipeline
- [ ] Monitoring/alerting (CloudWatch, PagerDuty)
- [ ] Disaster recovery testing

## Technology Stack

### Frontend
- Vue.js 3
- TypeScript
- Vite (bundler)
- ethers.js (blockchain interaction)
- AWS Amplify SDK
- Tailwind CSS

### Backend
- AWS Lambda (serverless)
- AWS Amplify backend
- AWS AppSync (GraphQL)
- DynamoDB

### Blockchain
- Solidity (smart contracts)
- Hardhat (development environment)
- Ethers.js + Web3.js (RPC clients)
- OpenZeppelin (contract libraries)

### Infrastructure
- AWS Cognito (auth)
- Private Ethereum (blockchain)
- IPFS (file storage)
- CloudWatch (monitoring)
- GitHub Actions (CI/CD)

## Key Metrics & KPIs

- Daily Active Users (DAU)
- Total entries created
- Average verification rate per entry
- Token velocity and holder distribution
- System uptime/reliability
- Transaction finality time

## Risks & Mitigation

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|-----------|
| Smart contract vulnerability | High | Critical | Formal verification, external audit, bug bounty |
| Blockchain consensus failure | Medium | High | Multi-sig governance, validator redundancy |
| Cognito integration issues | Low | Medium | Comprehensive integration testing |
| Token economics instability | Medium | High | Simulator/testing, adjustable parameters |
| IPFS availability | Medium | Medium | Backup storage with hot sync |

## Future Enhancements

1. **Decentralized Governance**: DAO for protocol changes
2. **Cross-chain Bridge**: Interop with other networks
3. **Privacy Features**: Zero-knowledge proofs for sensitive discussions
4. **Mobile Apps**: iOS/Android native clients
5. **AI Integration**: ML for content categorization and spam detection
6. **Institutional Partnerships**: White-label versions for research institutions
