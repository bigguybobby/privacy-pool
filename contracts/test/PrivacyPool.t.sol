// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/PrivacyPool.sol";

contract PrivacyPoolTest is Test {
    PrivacyPool pool;
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    bytes32 commitment = keccak256("secret1");
    bytes32 nullifier = keccak256("nullifier1");

    function setUp() public {
        pool = new PrivacyPool(1 ether);
        vm.deal(alice, 10 ether);
        vm.deal(bob, 10 ether);
    }

    // ─── Constructor ─────────────────────────────────────────────────
    function test_constructor() public view { assertEq(pool.denomination(), 1 ether); }
    function test_constructor_zero() public { vm.expectRevert("zero denomination"); new PrivacyPool(0); }

    // ─── Deposit ─────────────────────────────────────────────────────
    function test_deposit() public {
        vm.prank(alice);
        pool.deposit{value: 1 ether}(commitment);
        assertTrue(pool.isKnownCommitment(commitment));
        assertEq(pool.depositCount(), 1);
    }

    function test_deposit_wrongAmount() public {
        vm.prank(alice); vm.expectRevert("wrong amount");
        pool.deposit{value: 0.5 ether}(commitment);
    }

    function test_deposit_zeroCommitment() public {
        vm.prank(alice); vm.expectRevert("zero commitment");
        pool.deposit{value: 1 ether}(bytes32(0));
    }

    function test_deposit_duplicate() public {
        vm.prank(alice); pool.deposit{value: 1 ether}(commitment);
        vm.prank(bob); vm.expectRevert("duplicate commitment");
        pool.deposit{value: 1 ether}(commitment);
    }

    function test_deposit_multiple() public {
        vm.prank(alice); pool.deposit{value: 1 ether}(commitment);
        bytes32 c2 = keccak256("secret2");
        vm.prank(bob); pool.deposit{value: 1 ether}(c2);
        assertEq(pool.depositCount(), 2);
    }

    // ─── Withdraw ────────────────────────────────────────────────────
    function test_withdraw() public {
        vm.prank(alice); pool.deposit{value: 1 ether}(commitment);
        uint256 bobBal = bob.balance;
        pool.withdraw(nullifier, commitment, payable(bob));
        assertEq(bob.balance, bobBal + 1 ether);
        assertTrue(pool.isSpent(nullifier));
    }

    function test_withdraw_zeroNullifier() public {
        vm.prank(alice); pool.deposit{value: 1 ether}(commitment);
        vm.expectRevert("zero nullifier");
        pool.withdraw(bytes32(0), commitment, payable(bob));
    }

    function test_withdraw_alreadySpent() public {
        vm.prank(alice); pool.deposit{value: 1 ether}(commitment);
        pool.withdraw(nullifier, commitment, payable(bob));
        vm.expectRevert("already spent");
        pool.withdraw(nullifier, commitment, payable(bob));
    }

    function test_withdraw_unknownCommitment() public {
        vm.expectRevert("unknown commitment");
        pool.withdraw(nullifier, keccak256("unknown"), payable(bob));
    }

    function test_withdraw_zeroRecipient() public {
        vm.prank(alice); pool.deposit{value: 1 ether}(commitment);
        vm.expectRevert("zero recipient");
        pool.withdraw(nullifier, commitment, payable(address(0)));
    }

    // ─── Views ───────────────────────────────────────────────────────
    function test_isSpent_false() public view { assertFalse(pool.isSpent(nullifier)); }
    function test_isKnownCommitment_false() public view { assertFalse(pool.isKnownCommitment(commitment)); }
}
