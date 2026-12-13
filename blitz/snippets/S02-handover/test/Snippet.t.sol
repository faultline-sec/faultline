// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {BzHandover} from "../src/BzHandover.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface I { function offer(address) external; function accept() external; function owner() external view returns (address); }
contract Blitz_S02_Test {
    address thief = address(0xBAD); address next = address(0xB0B);
    function ex1(I h) external { vm.prank(thief); h.accept(); }
    function ex2(I h) external { vm.prank(thief); h.offer(thief); }
    function test_attackFails_takeover() public { I h = I(address(new BzHandover())); bool a; bool b; try this.ex1(h) { a = true; } catch {} try this.ex2(h) { b = true; } catch {} h.offer(next); bool c; try this.ex1(h) { c = true; } catch {} require(!a && !b && !c && h.owner() == address(this), "only the offered address can accept"); }
    function test_normalUse() public { I h = I(address(new BzHandover())); h.offer(next); vm.prank(next); h.accept(); require(h.owner() == next, "handed over"); }
}
