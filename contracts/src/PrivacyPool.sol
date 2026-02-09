// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title PrivacyPool — Commitment-based deposit/withdraw for privacy
contract PrivacyPool {
    uint256 public denomination;
    address public owner;
    uint256 public depositCount;

    mapping(bytes32 => bool) public commitments;
    mapping(bytes32 => bool) public nullifiers;

    event Deposit(bytes32 indexed commitment, uint256 index, uint256 timestamp);
    event Withdrawal(bytes32 indexed nullifier, address indexed recipient, uint256 amount);

    modifier onlyOwner() { require(msg.sender == owner, "not owner"); _; }

    constructor(uint256 _denomination) {
        require(_denomination > 0, "zero denomination");
        owner = msg.sender;
        denomination = _denomination;
    }

    function deposit(bytes32 _commitment) external payable {
        require(msg.value == denomination, "wrong amount");
        require(_commitment != bytes32(0), "zero commitment");
        require(!commitments[_commitment], "duplicate commitment");

        commitments[_commitment] = true;
        uint256 index = depositCount++;
        emit Deposit(_commitment, index, block.timestamp);
    }

    /// @notice Simplified withdraw — in production would use ZK proof
    /// @param _nullifier Unique nullifier to prevent double-spend
    /// @param _commitment The original commitment
    /// @param _recipient Where to send funds
    function withdraw(bytes32 _nullifier, bytes32 _commitment, address payable _recipient) external {
        require(_nullifier != bytes32(0), "zero nullifier");
        require(!nullifiers[_nullifier], "already spent");
        require(commitments[_commitment], "unknown commitment");
        require(_recipient != address(0), "zero recipient");

        nullifiers[_nullifier] = true;

        (bool ok,) = _recipient.call{value: denomination}("");
        require(ok, "transfer failed");
        emit Withdrawal(_nullifier, _recipient, denomination);
    }

    function isSpent(bytes32 _nullifier) external view returns (bool) {
        return nullifiers[_nullifier];
    }

    function isKnownCommitment(bytes32 _commitment) external view returns (bool) {
        return commitments[_commitment];
    }
}
