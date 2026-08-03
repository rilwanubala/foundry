// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/MyToken.sol";

contract MyTokenTest is Test {
    MyToken public token;
    address public owner = address(0x1);
    address public alice = address(0x2);
    address public bob = address(0x3);
    address public spender = address(0x4);

    uint256 public constant INITIAL_SUPPLY = 1000 ether;
    string public constant NAME = "MyToken";
    string public constant SYMBOL = "MTK";
    uint8 public constant DECIMALS = 18;

    function setUp() public {
        vm.prank(owner);
        token = new MyToken(NAME, SYMBOL, DECIMALS, INITIAL_SUPPLY);
    }

    // ------------------------------
    // Constructor & View Functions
    // ------------------------------

    function test_InitialState() public view {
        assertEq(token.name(), NAME);
        assertEq(token.symbol(), SYMBOL);
        assertEq(token.decimals(), DECIMALS);
        assertEq(token.totalSupply(), INITIAL_SUPPLY);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY);
        assertEq(token.balanceOf(address(0)), 0);
    }

    // ------------------------------
    // Transfer
    // ------------------------------

    function test_Transfer() public {
        uint256 amount = 100 ether;
        vm.prank(owner);
        bool success = token.transfer(alice, amount);
        assertTrue(success);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - amount);
        assertEq(token.balanceOf(alice), amount);

        // Event check using MyToken.Transfer
        vm.expectEmit(true, true, false, true);
        emit MyToken.Transfer(owner, alice, 0);
        vm.prank(owner);
        token.transfer(alice, 0);
    }

    function test_Transfer_InsufficientBalance() public {
        uint256 amount = INITIAL_SUPPLY + 1;
        vm.prank(owner);
        vm.expectRevert(
            abi.encodeWithSelector(
                MyToken.InsufficientBalance.selector,
                owner,
                INITIAL_SUPPLY,
                amount
            )
        );
        token.transfer(alice, amount);
    }

    function test_Transfer_ZeroAddressTo() public {
        vm.prank(owner);
        vm.expectRevert(MyToken.ZeroAddress.selector);
        token.transfer(address(0), 100 ether);
    }

    function test_Transfer_ZeroAmount() public {
        vm.prank(owner);
        bool success = token.transfer(alice, 0);
        assertTrue(success);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY);
        assertEq(token.balanceOf(alice), 0);
    }

    // ------------------------------
    // Approve & Allowance
    // ------------------------------

    function test_Approve() public {
        uint256 amount = 200 ether;
        vm.prank(owner);
        bool success = token.approve(spender, amount);
        assertTrue(success);
        assertEq(token.allowance(owner, spender), amount);

        vm.expectEmit(true, true, false, true);
        emit MyToken.Approval(owner, spender, amount);
        vm.prank(owner);
        token.approve(spender, amount);
    }

    function test_Approve_ZeroAddressSpender() public {
        vm.prank(owner);
        vm.expectRevert(MyToken.ZeroAddress.selector);
        token.approve(address(0), 100 ether);
    }

    function test_Approve_Overwrite() public {
        vm.prank(owner);
        token.approve(spender, 100 ether);
        vm.prank(owner);
        token.approve(spender, 200 ether);
        assertEq(token.allowance(owner, spender), 200 ether);
    }

    // ------------------------------
    // TransferFrom
    // ------------------------------

    function test_TransferFrom_Success() public {
        uint256 approveAmount = 200 ether;
        uint256 transferAmount = 150 ether;

        vm.prank(owner);
        token.approve(spender, approveAmount);

        vm.prank(spender);
        bool success = token.transferFrom(owner, alice, transferAmount);
        assertTrue(success);
        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - transferAmount);
        assertEq(token.balanceOf(alice), transferAmount);
        assertEq(token.allowance(owner, spender), approveAmount - transferAmount);
    }

    function test_TransferFrom_InsufficientAllowance() public {
        uint256 approveAmount = 100 ether;
        uint256 transferAmount = 150 ether;

        vm.prank(owner);
        token.approve(spender, approveAmount);

        vm.prank(spender);
        vm.expectRevert(
            abi.encodeWithSelector(
                MyToken.InsufficientAllowance.selector,
                spender,
                approveAmount,
                transferAmount
            )
        );
        token.transferFrom(owner, alice, transferAmount);
    }

    function test_TransferFrom_InsufficientBalance() public {
        uint256 approveAmount = INITIAL_SUPPLY + 1;
        uint256 transferAmount = INITIAL_SUPPLY + 1;

        vm.prank(owner);
        token.approve(spender, approveAmount);

        vm.prank(spender);
        vm.expectRevert(
            abi.encodeWithSelector(
                MyToken.InsufficientBalance.selector,
                owner,
                INITIAL_SUPPLY,
                transferAmount
            )
        );
        token.transferFrom(owner, alice, transferAmount);
    }

    function test_TransferFrom_ZeroAddressTo() public {
        uint256 amount = 100 ether;
        vm.prank(owner);
        token.approve(spender, amount);

        vm.prank(spender);
        vm.expectRevert(MyToken.ZeroAddress.selector);
        token.transferFrom(owner, address(0), amount);
    }

    // ------------------------------
    // Infinite Approval (type(uint256).max)
    // ------------------------------

    function test_TransferFrom_InfiniteApproval() public {
        uint256 infinite = type(uint256).max;
        uint256 transferAmount = 100 ether;

        vm.prank(owner);
        token.approve(spender, infinite);

        vm.prank(spender);
        token.transferFrom(owner, alice, transferAmount);
        assertEq(token.allowance(owner, spender), infinite);

        vm.prank(spender);
        token.transferFrom(owner, bob, transferAmount);
        assertEq(token.allowance(owner, spender), infinite);

        assertEq(token.balanceOf(owner), INITIAL_SUPPLY - 2 * transferAmount);
        assertEq(token.balanceOf(alice), transferAmount);
        assertEq(token.balanceOf(bob), transferAmount);
    }

    // ------------------------------
    // Events emitted by _spendAllowance
    // ------------------------------

    function test_AllowanceDecreaseEmitsEvent() public {
        uint256 approveAmount = 200 ether;
        uint256 spendAmount = 50 ether;

        vm.prank(owner);
        token.approve(spender, approveAmount);

        vm.expectEmit(true, true, false, true);
        emit MyToken.Approval(owner, spender, approveAmount - spendAmount);
        vm.prank(spender);
        token.transferFrom(owner, alice, spendAmount);
    }

    function test_AllowanceDecreaseDoesNotEmitForInfinite() public {
        uint256 infinite = type(uint256).max;
        uint256 spendAmount = 100 ether;

        vm.prank(owner);
        token.approve(spender, infinite);

        vm.prank(spender);
        token.transferFrom(owner, alice, spendAmount);
        assertEq(token.allowance(owner, spender), infinite);
    }

    // ------------------------------
    // Fuzzing (simple)
    // ------------------------------

    function testFuzz_Transfer(uint256 amount) public {
        uint256 transferAmount = bound(amount, 0, INITIAL_SUPPLY);
        uint256 ownerBalance = token.balanceOf(owner);
        uint256 aliceBalance = token.balanceOf(alice);

        vm.prank(owner);
        bool success = token.transfer(alice, transferAmount);
        assertTrue(success);

        assertEq(token.balanceOf(owner), ownerBalance - transferAmount);
        assertEq(token.balanceOf(alice), aliceBalance + transferAmount);
    }
}