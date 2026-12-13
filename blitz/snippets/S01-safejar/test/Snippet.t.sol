// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {BzGiftJar} from "../src/BzGiftJar.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface I { function tip(address) external payable; function collect() external; }
contract Thief { I j; constructor(I _j) { j = _j; } function go() external payable { j.tip{value: msg.value}(address(this)); j.collect(); } receive() external payable { if (address(j).balance >= 1 ether) j.collect(); } }
contract Blitz_S01_Test {
    function test_attackFails_reentrancy() public { I j = I(address(new BzGiftJar())); j.tip{value: 4 ether}(address(0xA11CE)); Thief t = new Thief(j); try t.go{value: 1 ether}() {} catch {} require(address(t).balance <= 1 ether && address(j).balance >= 4 ether, "re-entry pays nothing"); }
    function test_normalUse() public { I j = I(address(new BzGiftJar())); address a = address(0xA11CE); j.tip{value: 4 ether}(a); vm.prank(a); j.collect(); require(a.balance == 4 ether, "collected"); }
}
