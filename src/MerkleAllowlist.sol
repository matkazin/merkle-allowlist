// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title MerkleAllowlist
/// @notice Verifies Merkle proofs for an allowlist and records claims.
contract MerkleAllowlist {
    bytes32 public merkleRoot;
    mapping(bytes32 => bool) public isClaimed;

    error InvalidProof();
    error AlreadyClaimed();

    constructor(bytes32 initialRoot) {
        merkleRoot = initialRoot;
    }

    function claim(bytes32[] calldata proof, bytes32 leaf) external {
        if (isClaimed[leaf]) revert AlreadyClaimed();
        if (!_verify(proof, leaf)) revert InvalidProof();
        isClaimed[leaf] = true;
    }

    function verify(bytes32[] calldata proof, bytes32 leaf) external view returns (bool) {
        return _verify(proof, leaf);
    }

    function _verify(bytes32[] calldata proof, bytes32 leaf) internal view returns (bool) {
        bytes32 computed = leaf;
        for (uint256 i = 0; i < proof.length; i++) {
            bytes32 sibling = proof[i];
            if (computed <= sibling) {
                computed = keccak256(abi.encodePacked(computed, sibling));
            } else {
                computed = keccak256(abi.encodePacked(sibling, computed));
            }
        }
        return computed == merkleRoot;
    }
}
