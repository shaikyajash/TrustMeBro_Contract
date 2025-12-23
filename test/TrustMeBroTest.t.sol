// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {TrustMeBro} from "../src/TrustMeBro.sol";

// Import custom errors for testing
import {
    TransferToZeroAddress,
    TransferFromZeroAddress,
    InsufficientBalance,
    ApproveToZeroAddress,
    InsufficientAllowance,
    NotTheOwner,
    ContractPaused,
    AlreadyClaimedFaucet,
    FaucetWouldExceedCap,
    CapMustBeGreaterOrEqualInitialSupply,
    NewOwnerIsZeroAddress
} from "../src/TrustMeBro.sol";

contract TrustMeBroTest is Test {
    TrustMeBro public token;

    address public owner = address(1);
    address public user1 = address(2);
    address public user2 = address(3);

    uint256 constant INITIAL_SUPPLY = 1_000_000;
    uint256 constant CAP_SUPPLY = 10_000_000; // 10M cap
    uint256 constant TOTAL_SUPPLY = INITIAL_SUPPLY * 10 ** 18;
    uint256 constant FAUCET_AMOUNT = 10 * 10 ** 18;

    function setUp() public {
        vm.prank(owner);
        token = new TrustMeBro(INITIAL_SUPPLY, CAP_SUPPLY);
    }

    // ========== Deployment Tests ==========

    function test_Deployment() public view {
        assertEq(token.name(), "TrustMeBro");
        assertEq(token.symbol(), "TMB");
        assertEq(token.decimals(), 18);
        assertEq(token.totalSupply(), TOTAL_SUPPLY);
        assertEq(token.balanceOf(owner), TOTAL_SUPPLY);
        assertEq(token.cap(), CAP_SUPPLY * 10 ** 18);
        assertEq(token.owner(), owner);
        assertEq(token.paused(), false);
    }

    function test_DeploymentFailsInvalidCap() public {
        vm.expectRevert(CapMustBeGreaterOrEqualInitialSupply.selector);
        new TrustMeBro(1_000_000, 500_000); // Cap < Initial
    }

    // ========== Transfer Tests ==========

    function test_Transfer() public {
        uint256 amount = 100 * 10 ** 18;

        vm.prank(owner);
        bool success = token.transfer(user1, amount);

        assertTrue(success);
        assertEq(token.balanceOf(owner), TOTAL_SUPPLY - amount);
        assertEq(token.balanceOf(user1), amount);
    }

    function test_TransferFailsToZeroAddress() public {
        vm.prank(owner);
        vm.expectRevert(TransferToZeroAddress.selector);
        token.transfer(address(0), 100);
    }

    function test_TransferFailsInsufficientBalance() public {
        vm.prank(user1); // user1 has 0 balance
        vm.expectRevert(InsufficientBalance.selector);
        token.transfer(user2, 100);
    }

    function test_TransferFailsWhenPaused() public {
        vm.prank(owner);
        token.pause();

        vm.prank(owner);
        vm.expectRevert(ContractPaused.selector);
        token.transfer(user1, 100);
    }

    // ========== Approval Tests ==========

    function test_Approve() public {
        uint256 amount = 500 * 10 ** 18;

        vm.prank(owner);
        bool success = token.approve(user1, amount);

        assertTrue(success);
        assertEq(token.allowance(owner, user1), amount);
    }

    function test_ApproveFailsZeroAddress() public {
        vm.prank(owner);
        vm.expectRevert(ApproveToZeroAddress.selector);
        token.approve(address(0), 100);
    }

    // ========== TransferFrom Tests ==========

    function test_TransferFrom() public {
        uint256 amount = 200 * 10 ** 18;

        // Owner approves user1 to spend tokens
        vm.prank(owner);
        token.approve(user1, amount);

        // user1 transfers from owner to user2
        vm.prank(user1);
        bool success = token.transferFrom(owner, user2, amount);

        assertTrue(success);
        assertEq(token.balanceOf(owner), TOTAL_SUPPLY - amount);
        assertEq(token.balanceOf(user2), amount);
        assertEq(token.allowance(owner, user1), 0);
    }

    function test_TransferFromFailsInsufficientAllowance() public {
        vm.prank(owner);
        token.approve(user1, 50 * 10 ** 18);

        vm.prank(user1);
        vm.expectRevert(InsufficientAllowance.selector);
        token.transferFrom(owner, user2, 100 * 10 ** 18);
    }

    function test_TransferFromFailsInsufficientBalance() public {
        // user1 approves user2, but user1 has no balance
        vm.prank(user1);
        token.approve(user2, 100 * 10 ** 18);

        vm.prank(user2);
        vm.expectRevert(InsufficientBalance.selector);
        token.transferFrom(user1, owner, 100 * 10 ** 18);
    }

    function test_TransferFromFailsZeroAddresses() public {
        vm.prank(owner);
        token.approve(user1, 100 * 10 ** 18);

        vm.prank(user1);
        vm.expectRevert(TransferToZeroAddress.selector);
        token.transferFrom(owner, address(0), 50 * 10 ** 18);
    }

    // ========== Faucet Tests ==========

    function test_ClaimFaucet() public {
        vm.prank(user1);
        bool success = token.claimFaucet();

        assertTrue(success);
        assertEq(token.balanceOf(user1), FAUCET_AMOUNT);
        assertTrue(token.hasClaimedFaucet(user1));
    }

    function test_ClaimFaucetFailsAlreadyClaimed() public {
        vm.startPrank(user1);
        token.claimFaucet();

        vm.expectRevert(AlreadyClaimedFaucet.selector);
        token.claimFaucet();
        vm.stopPrank();
    }

    function test_ClaimFaucetFailsWhenPaused() public {
        vm.prank(owner);
        token.pause();

        vm.prank(user1);
        vm.expectRevert(ContractPaused.selector);
        token.claimFaucet();
    }

    // ========== Pause Tests ==========

    function test_Pause() public {
        vm.prank(owner);
        token.pause();

        assertTrue(token.paused());
    }

    function test_Unpause() public {
        vm.startPrank(owner);
        token.pause();
        token.unpause();
        vm.stopPrank();

        assertFalse(token.paused());
    }

    function test_PauseFailsNotOwner() public {
        vm.prank(user1);
        vm.expectRevert(NotTheOwner.selector);
        token.pause();
    }

    // ========== Ownership Tests ==========

    function test_TransferOwnership() public {
        vm.prank(owner);
        token.transferOwnership(user1);

        assertEq(token.owner(), user1);
    }

    function test_TransferOwnershipFailsNotOwner() public {
        vm.prank(user1);
        vm.expectRevert(NotTheOwner.selector);
        token.transferOwnership(user2);
    }

    function test_TransferOwnershipFailsZeroAddress() public {
        vm.prank(owner);
        vm.expectRevert(NewOwnerIsZeroAddress.selector);
        token.transferOwnership(address(0));
    }

    // ========== Edge Case Tests ==========

    function test_MultipleApprovals() public {
        vm.startPrank(owner);
        token.approve(user1, 100 * 10 ** 18);
        token.approve(user2, 200 * 10 ** 18);
        vm.stopPrank();

        assertEq(token.allowance(owner, user1), 100 * 10 ** 18);
        assertEq(token.allowance(owner, user2), 200 * 10 ** 18);
    }

    function test_BalanceOfZeroAddress() public view {
        assertEq(token.balanceOf(address(0)), 0);
    }

    // ========== Fuzz Tests ==========

    function testFuzz_Transfer(uint256 amount) public {
        vm.assume(amount > 0 && amount <= TOTAL_SUPPLY);

        vm.prank(owner);
        token.transfer(user1, amount);

        assertEq(token.balanceOf(user1), amount);
        assertEq(token.balanceOf(owner), TOTAL_SUPPLY - amount);
    }

    function testFuzz_Approve(uint256 amount) public {
        vm.assume(amount > 0 && amount <= type(uint256).max);

        vm.prank(owner);
        token.approve(user1, amount);

        assertEq(token.allowance(owner, user1), amount);
    }
}
