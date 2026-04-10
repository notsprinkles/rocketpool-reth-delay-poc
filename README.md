# Rocket Pool rETH Deposit Delay Bypass PoC

## Summary

The rETH deposit delay mechanism is nonfunctional because the protocol reads a per-user deposit block (`user.deposit.block`) but never writes it anywhere in the codebase.

As a result, the configured deposit delay is never enforced, allowing immediate post-deposit transfer and burn of rETH.

---

## Root Cause

In `RocketTokenRETH._beforeTokenTransfer()`:

- The contract checks `user.deposit.block`
- The delay is only enforced if this value is nonzero
- If zero, no delay is applied

However:

- There is no code path that sets `user.deposit.block`
- Therefore, the delay check is never triggered

---

## Expected Behavior

After depositing ETH and minting rETH:

- The user should be restricted from transferring or burning rETH for the configured delay period (e.g., ~24 hours)

---

## Actual Behavior

- Users can transfer or burn rETH immediately after deposit
- The delay is never enforced

---

## Impact

- The protocol includes a configurable deposit delay that is intended to restrict immediate post-deposit token movement
- Because `user.deposit.block` is never initialized, this protection is completely bypassed
- Users can act immediately after minting rETH, including during snapshot-based pricing windows

This removes an intended safeguard against timing-based interactions.

---

## Proof of Concept

This repository contains a runnable Foundry test suite demonstrating:

1. Deposit delay is configured
2. Delay depends on `user.deposit.block`
3. `user.deposit.block` is never set
4. Immediate transfer and burn succeed
5. When the deposit block is manually set, the same actions correctly revert

---

## Setup

Install Foundry:

```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

---

## Run the PoC

```bash
forge test -vv
```

---

## Expected Output

All tests should pass.

Key tests:

- `test_ImmediateTransferSucceedsBecauseDelayIsDead`
- `test_ImmediateBurnSucceedsBecauseDepositBlockIsNeverSet`
- `test_IntendedDelayWouldBlockImmediateTransfer`

These demonstrate:

- **Actual behavior:** no delay enforced
- **Intended behavior:** delay blocks transfer when deposit block is set

---

## Key Observation

The delay enforcement logic depends entirely on:

```solidity
keccak256(abi.encodePacked("user.deposit.block", user))
```

However:

- This value is **read** during transfer/burn
- It is **never written** anywhere in the codebase

As a result:

- `lastDepositBlock` is always `0`
- The delay condition is never triggered

---

## Recommendation

Ensure `user.deposit.block` is set at the time of deposit or mint:

```solidity
bytes32 key = keccak256(abi.encodePacked("user.deposit.block", user));
setUint(key, block.number);
```

This should be executed during deposit handling or rETH minting.

---

## Notes

- This PoC demonstrates the logic flaw in isolation using a minimal Foundry test harness
- It reproduces the exact delay enforcement pattern used in `RocketTokenRETH`
- Repository-wide search confirms there is no code path that sets `user.deposit.block`
- The issue is not dependent on external oracle manipulation or privileged access
- The PoC shows both:
  - Actual behavior (no delay enforced)
  - Intended behavior (delay enforced when deposit block is present)

This demonstrates that the deposit delay mechanism is structurally nonfunctional.