// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {BzGoal} from "../src/BzGoal.sol";
import {BzGoalFixed} from "../src/BzGoalFixed.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface I { function donate() external payable; function finish() external; }
contract Blitz_V07_Test {
    receive() external payable {}
    function _d(bool f) internal returns (I g) { g = f ? I(address(new BzGoalFixed())) : I(address(new BzGoal())); g.donate{value: 3 ether}(); }
    function ex(I g) external { vm.deal(address(0xBAD), 1); vm.prank(address(0xBAD)); g.donate{value: 1}(); g.finish(); }
    function test_exploitWorksOnVulnerable() public { I g = _d(false); bool ok; try this.ex(g) { ok = true; } catch {} require(!ok, "one extra wei locks the fund"); }
    function test_exploitFailsOnFixed() public { I g = _d(true); uint256 b = address(this).balance; this.ex(g); require(address(this).balance == b + 3 ether + 1, "paid out"); }
    function _n(I g) internal { uint256 b = address(this).balance; g.finish(); require(address(this).balance == b + 3 ether, "paid out"); }
    function test_normalUseVulnerable() public { _n(_d(false)); }
    function test_normalUseFixed() public { _n(_d(true)); }
}
