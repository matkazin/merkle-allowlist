# Deployment checklist

- [ ] Build the Merkle tree with the production leaf encoding.
- [ ] Confirm the root is non-zero.
- [ ] Compile with solc 0.8.20 or newer.
- [ ] Deploy `MerkleAllowlist` with the production root.
- [ ] Verify `merkleRoot()` and `admin()` after deployment.
- [ ] Decide whether claims should start open or paused.
- [ ] Publish the tree builder version and leaf encoding.
- [ ] Test `claim` with one known proof on a test network.
- [ ] Test `claimBatch` with at least two leaves.
- [ ] Confirm repeat claims revert with `AlreadyClaimed`.
- [ ] Confirm invalid proofs revert with `InvalidProof`.
- [ ] Transfer admin to the operations address if needed.
- [ ] Record deployment block, address, and root in release notes.
