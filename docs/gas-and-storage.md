# Gas and storage notes

## Storage layout

| Slot | Value | Notes |
| --- | --- | --- |
| 0 | `merkleRoot` | bytes32 root |
| 1 | `admin` | address |
| 2 | `claimsOpen` | bool |
| 3 | `totalClaims` | uint256 |
| 4 | `_claimed` | mapping(bytes32 => bool) |
| 5 | `claimedAt` | mapping(bytes32 => uint256) |
| 6 | `claimedBy` | mapping(bytes32 => address) |

The mappings occupy one slot each for their base pointer. Per-leaf storage is written only on the first successful claim.

## Claim costs

- A first claim writes one boolean, one timestamp, and one address.
- A repeat claim reverts before storage writes.
- `verify` is a view function and costs no gas when called externally.
- `claimBatch` saves transaction overhead but each proof still costs hashing gas.
- The 32-sibling limit bounds worst-case proof verification.

## Operational notes

- Rotating the root does not clear old claims.
- Use a tree builder that sorts pairs consistently with `_verify`.
- Keep batch sizes modest so block gas limits remain predictable.
- Emit and index leaf values so clients can reconcile claims from logs.
