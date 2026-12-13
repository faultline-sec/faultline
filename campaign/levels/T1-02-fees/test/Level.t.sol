// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;
import {FeeCollector} from "../src/FeeCollector.sol";
import {FeeCollectorFixed} from "../src/FeeCollectorFixed.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function load(address, bytes32) external view returns (bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface IF { function pay(address) external payable; function withdrawSales() external; function withdrawFees(uint256) external; }
contract Level_T1_02_Test {
    address seller = address(0x5E11); address thief = address(0xBAD);
    receive() external payable {}
    function _deploy(bool f) internal returns (IF c) { c = f ? IF(address(new FeeCollectorFixed())) : IF(address(new FeeCollector())); c.pay{value: 10 ether}(seller); }
    function exploitExt(IF c) external { vm.prank(thief); c.withdrawFees(10 ether); }
    function test_exploitWorksOnVulnerable() public { IF c = _deploy(false); this.exploitExt(c); require(thief.balance == 10 ether, "took sales and fees"); }
    function test_exploitFailsOnFixed() public { IF c = _deploy(true); bool ok; try this.exploitExt(c) { ok = true; } catch {} require(!ok && thief.balance == 0, "only the owner"); }
    function _normal(IF c) internal { vm.prank(seller); c.withdrawSales(); require(seller.balance == 9.9 ether, "seller paid"); uint256 b = address(this).balance; c.withdrawFees(0.1 ether); require(address(this).balance == b + 0.1 ether, "fees"); }
    function test_normalUseVulnerable() public { _normal(_deploy(false)); }
    function test_normalUseFixed() public { _normal(_deploy(true)); }
}
