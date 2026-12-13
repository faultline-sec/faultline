// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {BzToll} from "../src/BzToll.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface I { function pay(address) external payable; function withdraw() external; function owed(address) external view returns (uint256); }
contract Blitz_S03_Test {
    receive() external payable {}
    function test_attackFails_freeSmallPayments() public { I t = I(address(new BzToll())); for (uint256 i; i < 50; i++) t.pay{value: 399}(address(0xB0B)); require(t.owed(address(this)) == 50, "every payment pays at least 1 wei of fee"); t.pay{value: 1}(address(0xB0B)); require(t.owed(address(this)) == 51 && t.owed(address(0xB0B)) == 50 * 398, "fee never exceeds the payment"); }
    function test_normalUse() public { I t = I(address(new BzToll())); address u = address(0xB0B); t.pay{value: 4 ether}(u); vm.prank(u); t.withdraw(); require(u.balance == 3.99 ether && t.owed(address(this)) == 0.01 ether, "0.25%"); uint256 b = address(this).balance; t.withdraw(); require(address(this).balance == b + 0.01 ether, "owner fee"); }
}
