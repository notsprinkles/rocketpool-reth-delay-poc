// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/VulnerableDelay.sol";

contract VulnerableDelayTest is Test {
    VulnerableDelay internal token;

    address internal alice = address(0xA11CE);
    address internal bob = address(0xB0B);

    function setUp() public {
        token = new VulnerableDelay(5760); // ~24h delay
        vm.deal(alice, 10 ether);
    }

    function test_ImmediateTransferShouldBeBlockedButIsNot() public {
        vm.startPrank(alice);

        token.deposit{value: 1 ether}();

        //Confirm deposit block NEVER set
        uint256 storedBlock = token.getStoredDepositBlock(alice);
        assertEq(storedBlock, 0);

        //This SHOULD revert if delay worked
        token.transferOut(bob, 1 ether);

        assertEq(token.balances(bob), 1 ether);

        vm.stopPrank();
    }

    function test_ImmediateBurnShouldBeBlockedButIsNot() public {
        vm.startPrank(alice);

        token.deposit{value: 1 ether}();

        uint256 storedBlock = token.getStoredDepositBlock(alice);
        assertEq(storedBlock, 0);

        //Should revert — but doesn't
        token.burn(1 ether);

        assertEq(token.balances(alice), 0);

        vm.stopPrank();
    }
}