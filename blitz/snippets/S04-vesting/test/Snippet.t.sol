// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {BzVesting} from "../src/BzVesting.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface I { function claim() external; }
contract Blitz_S04_Test {
    address ben = address(0xB0B);
    function _d() internal returns (I v) { vm.warp(1000 days); v = I(address(new BzVesting{value: 10 ether}(ben))); }
    function test_attackFails_earlyOrDouble() public { I v = _d(); vm.warp(1000 days + 25 days); vm.prank(address(0xBAD)); v.claim(); v.claim(); v.claim(); require(ben.balance == 2.5 ether && address(0xBAD).balance == 0, "only what has vested, only to the beneficiary"); }
    function test_normalUse() public { I v = _d(); vm.warp(1000 days + 50 days); v.claim(); require(ben.balance == 5 ether, "half"); vm.warp(1000 days + 500 days); v.claim(); require(ben.balance == 10 ether, "all"); }
}
