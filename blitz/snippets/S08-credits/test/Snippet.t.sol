// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {BzCredits} from "../src/BzCredits.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface I { function allow(address, uint256) external; function moveFrom(address, address, uint256) external; function creditsOf(address) external view returns (uint256); }
contract Blitz_S08_Test {
    address sp = address(0xBAD);
    function pull(I c, uint256 x) external { vm.prank(sp); c.moveFrom(address(this), sp, x); }
    function test_attackFails_spendBeyondAllowance() public { I c = I(address(new BzCredits())); bool a; bool b; bool d; try this.pull(c, 1) { a = true; } catch {} c.allow(sp, 100); try this.pull(c, 101) { b = true; } catch {} this.pull(c, 100); try this.pull(c, 1) { d = true; } catch {} require(!a && !b && !d && c.creditsOf(sp) == 100, "the allowance is enforced and used up"); }
    function test_normalUse() public { I c = I(address(new BzCredits())); c.allow(sp, 300); this.pull(c, 120); this.pull(c, 180); require(c.creditsOf(sp) == 300 && c.creditsOf(address(this)) == 700, "moved"); }
}
