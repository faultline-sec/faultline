// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {BzRefunds} from "../src/BzRefunds.sol";
import {BzRefundsFixed} from "../src/BzRefundsFixed.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface I { function credit(address) external payable; function collect() external; function owed(address) external view returns (uint256); }
contract Wallet { uint256 public got; function pull(I r) external { r.collect(); } receive() external payable { got += msg.value; } }
contract Blitz_V04_Test {
    function _d(bool f) internal returns (I r) { r = f ? I(address(new BzRefundsFixed())) : I(address(new BzRefunds())); }
    function _ex(I r) internal returns (Wallet w) { w = new Wallet(); r.credit{value: 2 ether}(address(w)); try w.pull(r) {} catch {} }
    function test_exploitWorksOnVulnerable() public { I r = _d(false); Wallet w = _ex(r); require(address(w).balance == 0 && r.owed(address(w)) == 0, "refund silently lost"); }
    function test_exploitFailsOnFixed() public { I r = _d(true); Wallet w = _ex(r); require(address(w).balance == 2 ether, "wallet paid"); }
    function _n(I r) internal { address u = address(0xB0B); r.credit{value: 1 ether}(u); vm.prank(u); r.collect(); require(u.balance == 1 ether, "paid"); }
    function test_normalUseVulnerable() public { _n(_d(false)); }
    function test_normalUseFixed() public { _n(_d(true)); }
}
