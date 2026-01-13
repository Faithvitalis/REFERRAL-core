# REFERRAL-core

## Referral Reward Engine Smart Contract

This contract implements a referral reward system for Stacks (STX) using Clarity. It allows users to register referrers, enables authorized app contracts to trigger referral rewards, and lets referrers claim their accumulated STX rewards.


### Features

- **One-time Referral Registration:**  
  Users can register a referrer only once. Self-referral is prevented.

- **Authorized App Contracts:**  
  Only contracts authorized by the owner can trigger referral rewards.

- **Reward Accumulation:**  
  Referrers earn STX rewards for each successful referral event.

- **Claiming Rewards:**  
  Referrers can claim their accumulated rewards at any time.

- **Admin Controls:**  
  Contract owner can authorize or revoke app contracts.

- **Clarinet-Friendly:**  
  - No loops  
  - Small maps  
  - Deterministic logic  
  - Easy to test


### Data Storage

- `referrer-of`: Maps user to their referrer.
- `referral-count`: Tracks the number of successful referrals per referrer.
- `rewards-earned`: Tracks accumulated rewards (in microSTX) per referrer.
- `authorized-callers`: Maps authorized app contracts.



### Key Functions

#### Read-Only

- `get-referrer(user)`: Returns the referrer for a user.
- `get-referral-count(referrer)`: Returns the referral count for a referrer.
- `get-rewards(referrer)`: Returns the accumulated rewards for a referrer.
- `is-authorized(caller)`: Checks if a contract is authorized.

#### Admin

- `authorize-caller(caller)`: Authorizes an app contract.
- `revoke-caller(caller)`: Revokes authorization for an app contract.

#### User

- `register-referral(referrer)`: Registers a referrer for the user.

#### App/Protocol

- `trigger-referral(user)`: Called by authorized contracts to trigger a referral event.

#### Claiming

- `claim-rewards()`: Allows referrers to claim their STX rewards.


### Error Codes

- `err-not-authorized`: Unauthorized action.
- `err-already-referred`: User already registered a referrer.
- `err-self-referral`: Self-referral attempt.
- `err-no-rewards`: No rewards to claim.
- `err-invalid-reward`: Invalid reward action.

### Usage

1. **Register a Referrer:**  
   Users call `register-referral` with their referrer's principal.

2. **Authorize App Contracts:**  
   Contract owner calls `authorize-caller` for app contracts.

3. **Trigger Referral:**  
   Authorized contracts call `trigger-referral` when a referral event occurs.

4. **Claim Rewards:**  
   Referrers call `claim-rewards` to receive their STX.
