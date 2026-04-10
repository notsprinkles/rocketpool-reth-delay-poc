// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/StalePricingDelay.sol";

contract StalePricingDelayTest is Test {
    StalePricingDelay internal token;

    address internal alice = address(0xA11CE);
    address internal bob = address(0xB0B);

    function setUp() public {
        vm.deal(alice, 10 ether);

        // Favorable stale snapshot:
        // 100 ETH backing, 200 rETH supply
        // so 1 ETH -> 2 rETH
        token = new StalePricingDelay(5760, 100 ether, 200 ether);
    }

    function test_StaleSnapshotChangesMintAmount() public {
        uint256 firstMint = token.getRethValue(1 ether);
        assertEq(firstMint, 2 ether);

        token.setSnapshot(200 ether, 200 ether);
        uint256 secondMint = token.getRethValue(1 ether);
        assertEq(secondMint, 1 ether);
    }

    function test_ImmediateBurnSucceedsBecauseDepositBlockIsNeverSet() public {
        vm.startPrank(alice);

        token.deposit{value: 1 ether}();

        uint256 storedBlock = token.getStoredDepositBlock(alice);
        assertEq(storedBlock, 0);

        uint256 minted = token.balances(alice);
        assertEq(minted, 2 ether);

        uint256 ethOut = token.burn(minted);
        assertEq(ethOut, 1 ether);

        vm.stopPrank();
    }

    function test_ImmediateTransferSucceedsBecauseDelayIsDead() public {
        vm.startPrank(alice);

        token.deposit{value: 1 ether}();

        uint256 storedBlock = token.getStoredDepositBlock(alice);
        assertEq(storedBlock, 0);

        token.transferOut(bob, 2 ether);
        assertEq(token.balances(bob), 2 ether);

        vm.stopPrank();
    }

    function test_IntendedDelayWouldBlockImmediateTransfer() public {
        vm.startPrank(alice);
        token.deposit{value: 1 ether}();
        vm.stopPrank();

        bytes32 mappingKey = keccak256(abi.encodePacked("user.deposit.block", alice));
        bytes32 storageSlot = keccak256(abi.encode(mappingKey, uint256(1)));

        vm.store(address(token), storageSlot, bytes32(uint256(block.number)));

        assertEq(token.getStoredDepositBlock(alice), block.number);

        vm.startPrank(alice);
        vm.expectRevert(bytes("Not enough time has passed since deposit"));
        token.transferOut(bob, 2 ether);
        vm.stopPrank();
    }
}