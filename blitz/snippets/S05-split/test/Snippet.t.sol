// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {BzSplit} from "../src/BzSplit.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface I { function split(address[] calldata) external payable; function withdraw() external; function owed(address) external view returns (uint256); }
contract Blocker { receive() external payable { revert("no"); } }
contract Blitz_S05_Test {
    receive() external payable {}
    function test_attackFails_blockingRecipientOrLostDust() public { I s = I(address(new BzSplit())); address[] memory to = new address[](3); to[0] = address(new Blocker()); to[1] = address(0xB0B); to[2] = address(0xC0C); s.split{value: 100}(to); require(s.owed(address(0xB0B)) == 33 && s.owed(address(this)) == 1, "a reverting recipient blocks nobody; dust goes back to the payer"); vm.prank(address(0xB0B)); s.withdraw(); require(address(0xB0B).balance == 33, "paid"); }
    function test_normalUse() public { I s = I(address(new BzSplit())); address[] memory to = new address[](2); to[0] = address(0xB0B); to[1] = address(0xC0C); s.split{value: 2 ether}(to); vm.prank(address(0xC0C)); s.withdraw(); require(address(0xC0C).balance == 1 ether, "half each"); }
}
