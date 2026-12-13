# Merkle proof notes

The contract treats leaves as opaque `bytes32` values. The off-chain tree builder is responsible for the leaf encoding and for publishing the same convention to clients.

## Pair ordering

`_verify` sorts each computed hash and sibling before hashing:

- if `computed <= sibling`, hash `computed || sibling`
- otherwise, hash `sibling || computed`

This keeps proofs stable even when the tree builder emits siblings in a different order.

## Example leaf

```solidity
bytes32 leaf = keccak256(abi.encodePacked(account));
```

Use the same encoding when building the tree and when calling `claim`. The contract rejects `bytes32(0)` and leaves that were already claimed.

## Proof limits

Proofs longer than `MAX_PROOF_LENGTH` are rejected. A single-leaf tree can use an empty proof when the root equals the leaf.

## Batch claims

`claimBatch` is atomic: if any proof fails, the whole transaction reverts. This keeps a batch from partially consuming claims.
