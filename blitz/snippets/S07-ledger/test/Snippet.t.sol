// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {BzLedger} from "../src/BzLedger.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface I { function award(address, uint256) external; function points(address) external view returns (uint64); }
contract Blitz_S07_Test {
    address u = address(0xB0B);
    function a1(I l, uint256 x) external { l.award(u, x); }
    function a2(I l) external { vm.prank(address(0xBAD)); l.award(address(0xBAD), 1); }
    function test_attackFails_truncationOrOverflow() public { I l = I(address(new BzLedger())); bool a; bool b; bool c; try this.a1(l, uint256(type(uint64).max) + 1) { a = true; } catch {} l.award(u, type(uint64).max); try this.a1(l, 1) { b = true; } catch {} try this.a2(l) { c = true; } catch {} require(!a && !b && !c && l.points(u) == type(uint64).max, "no silent truncation, no wrap, owner only"); }
    function test_normalUse() public { I l = I(address(new BzLedger())); l.award(u, 500); l.award(u, 250); require(l.points(u) == 750, "awarded"); }
}
