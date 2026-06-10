// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title MerkleAllowlist
/// @notice Verifies Merkle proofs for an allowlist and records each successful claim.
/// @dev Leaves are app-defined identifiers. A common convention is keccak256(abi.encodePacked(account)).
contract MerkleAllowlist {
    /// @notice Current Merkle root for the allowlist.
    bytes32 public merkleRoot;

    /// @notice Address allowed to rotate the root and pause claims.
    address public admin;

    /// @notice Whether new claims are currently accepted.
    bool public claimsOpen;

    /// @notice Number of leaves claimed since deployment.
    uint256 public totalClaims;

    /// @notice Maximum accepted proof length.
    uint256 public constant MAX_PROOF_LENGTH = 32;

    /// @notice Maximum leaves accepted by one batch claim.
    uint256 public constant MAX_BATCH_SIZE = 50;

    mapping(bytes32 => bool) private _claimed;

    /// @notice Timestamp recorded for each claimed leaf.
    mapping(bytes32 => uint256) public claimedAt;

    /// @notice Caller that recorded each claimed leaf.
    mapping(bytes32 => address) public claimedBy;

    /// @notice Emitted when the Merkle root changes.
    event RootUpdated(bytes32 indexed previousRoot, bytes32 indexed newRoot);

    /// @notice Emitted when claims are opened or closed.
    event ClaimsOpenChanged(bool indexed open);

    /// @notice Emitted when a leaf is claimed.
    event Claimed(bytes32 indexed leaf, address indexed caller, uint256 timestamp);

    /// @notice Emitted when admin control moves to a new address.
    event AdminTransferred(address indexed previousAdmin, address indexed newAdmin);

    error NotAdmin();
    error ClaimsClosed();
    error InvalidProof();
    error AlreadyClaimed();
    error ZeroRoot();
    error ZeroLeaf();
    error ZeroAddress();
    error EmptyBatch();
    error BatchTooLarge();
    error ProofTooLong();
    error LengthMismatch();

    modifier onlyAdmin() {
        if (msg.sender != admin) revert NotAdmin();
        _;
    }

    /// @param initialRoot Non-zero Merkle root for the initial allowlist.
    constructor(bytes32 initialRoot) {
        if (initialRoot == bytes32(0)) revert ZeroRoot();
        admin = msg.sender;
        merkleRoot = initialRoot;
        claimsOpen = true;
        emit RootUpdated(bytes32(0), initialRoot);
        emit AdminTransferred(address(0), msg.sender);
    }

    /// @notice Claim a leaf with a Merkle proof.
    /// @param proof Sibling hashes from the leaf to the root.
    /// @param leaf Allowlist leaf to mark as claimed.
    function claim(bytes32[] calldata proof, bytes32 leaf) external {
        _claim(proof, leaf, msg.sender);
    }

    /// @notice Claim several leaves in one transaction.
    /// @dev Each proof is verified independently against the current root.
    /// @param leaves Leaves to claim.
    /// @param proofs Merkle proofs aligned by index with `leaves`.
    function claimBatch(bytes32[] calldata leaves, bytes32[][] calldata proofs) external {
        if (leaves.length != proofs.length) revert LengthMismatch();
        if (leaves.length == 0) revert EmptyBatch();
        if (leaves.length > MAX_BATCH_SIZE) revert BatchTooLarge();

        for (uint256 i = 0; i < leaves.length; i++) {
            _claim(proofs[i], leaves[i], msg.sender);
        }
    }

    /// @notice Check a proof against the current root without changing state.
    /// @param proof Sibling hashes from the leaf to the root.
    /// @param leaf Leaf to verify.
    /// @return valid True when the proof resolves to `merkleRoot`.
    function verify(bytes32[] calldata proof, bytes32 leaf) external view returns (bool valid) {
        if (proof.length > MAX_PROOF_LENGTH) return false;
        return _verify(proof, leaf);
    }

    /// @notice Return whether a leaf has already been claimed.
    function isClaimed(bytes32 leaf) external view returns (bool) {
        return _claimed[leaf];
    }

    /// @notice Return the recorded claim data for a leaf.
    /// @return claimed True when the leaf was claimed.
    /// @return timestamp Block timestamp recorded at claim time.
    /// @return caller Address that submitted the successful claim.
    function claimRecord(bytes32 leaf) external view returns (bool claimed, uint256 timestamp, address caller) {
        return (_claimed[leaf], claimedAt[leaf], claimedBy[leaf]);
    }

    /// @notice Return current root and claim counters in one call.
    function allowlistState() external view returns (bytes32 root, bool open, uint256 claims) {
        return (merkleRoot, claimsOpen, totalClaims);
    }

    /// @notice Return claim status for several leaves in one call.
    function batchClaimed(bytes32[] calldata leaves) external view returns (bool[] memory statuses) {
        statuses = new bool[](leaves.length);
        for (uint256 i = 0; i < leaves.length; i++) {
            statuses[i] = _claimed[leaves[i]];
        }
    }

    /// @notice Preview proof validity and claim state for a leaf.
    function previewClaim(bytes32[] calldata proof, bytes32 leaf) external view returns (bool valid, bool claimed) {
        valid = proof.length <= MAX_PROOF_LENGTH && _verify(proof, leaf);
        claimed = _claimed[leaf];
    }

    /// @notice Rotate the allowlist root.
    /// @dev Existing claims remain recorded after a root rotation.
    function setMerkleRoot(bytes32 newRoot) external onlyAdmin {
        if (newRoot == bytes32(0)) revert ZeroRoot();
        bytes32 previousRoot = merkleRoot;
        merkleRoot = newRoot;
        emit RootUpdated(previousRoot, newRoot);
    }

    /// @notice Open or close new claims.
    function setClaimsOpen(bool open) external onlyAdmin {
        claimsOpen = open;
        emit ClaimsOpenChanged(open);
    }

    /// @notice Move admin control to another address.
    function transferAdmin(address newAdmin) external onlyAdmin {
        if (newAdmin == address(0)) revert ZeroAddress();
        address previousAdmin = admin;
        admin = newAdmin;
        emit AdminTransferred(previousAdmin, newAdmin);
    }

    function _claim(bytes32[] calldata proof, bytes32 leaf, address caller) internal {
        if (!claimsOpen) revert ClaimsClosed();
        if (leaf == bytes32(0)) revert ZeroLeaf();
        if (_claimed[leaf]) revert AlreadyClaimed();
        if (proof.length > MAX_PROOF_LENGTH) revert ProofTooLong();
        if (!_verify(proof, leaf)) revert InvalidProof();

        _claimed[leaf] = true;
        claimedAt[leaf] = block.timestamp;
        claimedBy[leaf] = caller;
        totalClaims += 1;
        emit Claimed(leaf, caller, block.timestamp);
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
