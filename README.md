# merkle-allowlist

Compile the standalone allowlist contract:

```sh
./scripts/compile.sh
```

Expected output:

```text
compiled MerkleAllowlist into out
abi: out/MerkleAllowlist.abi
bin: out/MerkleAllowlist.bin
```

The contract verifies Merkle proofs for an allowlist and records each claimed leaf. It is a single Solidity file with no imports, so it can be compiled with stock `solc` 0.8.20 or newer.

## How it works

1. The admin deploys the contract with a non-zero Merkle root.
2. A caller submits `claim(proof, leaf)`.
3. The contract hashes the leaf upward using the supplied sibling hashes.
4. A successful proof marks the leaf as claimed and increments `totalClaims`.
5. The admin can rotate the root, pause claims, or transfer admin control.

The proof verifier sorts each pair of hashes before hashing. Leaves and proofs must use the same ordering convention.

## Leaf encoding

Leaves are opaque `bytes32` values. A common pattern is:

```solidity
bytes32 leaf = keccak256(abi.encodePacked(account));
```

Use the same encoding in the off-chain tree builder and in the claim call. The contract rejects `bytes32(0)`.

## Contract API

- `claim(bytes32[] proof, bytes32 leaf)` records one claim.
- `claimBatch(bytes32[] leaves, bytes32[][] proofs)` records up to 50 claims.
- `verify(bytes32[] proof, bytes32 leaf)` checks a proof without changing state.
- `isClaimed(bytes32 leaf)` returns whether a leaf has been recorded.
- `claimRecord(bytes32 leaf)` returns the claim flag, timestamp, and caller.
- `setMerkleRoot(bytes32 newRoot)` rotates the root. Admin only.
- `setClaimsOpen(bool open)` pauses or resumes claims. Admin only.
- `transferAdmin(address newAdmin)` moves admin control. Admin only.

## Build and test

The repository has no npm, Foundry, or Hardhat dependency. The compile helper calls `solc` directly:

```sh
./scripts/compile.sh ./out
solc --version
```

For a quick check, compile the contract and confirm that `out/MerkleAllowlist.bin` is non-empty.

## Deployment notes

- Deploy with a root produced by the same tree builder used by clients.
- Keep the admin key separate from the claim relayer.
- Existing claims stay recorded after a root rotation.
- Proof paths longer than 32 siblings are rejected.
- Batch claims are capped at 50 leaves per transaction.

## Project layout

```text
src/MerkleAllowlist.sol      main contract
scripts/compile.sh           solc helper
docs/gas-and-storage.md      storage and gas notes
docs/deployment-checklist.md release checklist
```

## Limitations and license

The contract records claims but does not distribute tokens, ETH, or off-chain benefits. Integrations must read `isClaimed` or `claimRecord` before granting access. Released under the MIT license.
