// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {BzVoucher} from "../src/BzVoucher.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface I { function redeem(uint256, uint256, uint8, bytes32, bytes32) external; }
contract Blitz_S06_Test {
    address user = address(0xB0B); address thief = address(0xBAD);
    function _d() internal returns (I c, uint8 v, bytes32 r, bytes32 s) { address signer = vm.addr(7); c = I(address(new BzVoucher{value: 5 ether}(signer))); (v, r, s) = vm.sign(7, keccak256(abi.encode(block.chainid, address(c), user, uint256(1 ether), uint256(1)))); }
    function r1(I c, address who, uint256 amt, uint8 v, bytes32 r, bytes32 s) external { vm.prank(who); c.redeem(amt, 1, v, r, s); }
    function test_attackFails_replayStealForge() public { (I c, uint8 v, bytes32 r, bytes32 s) = _d(); this.r1(c, user, 1 ether, v, r, s); bool a; bool b; bool d; bool e; bool f;
        try this.r1(c, user, 1 ether, v, r, s) { a = true; } catch {}
        try this.r1(c, thief, 1 ether, v, r, s) { b = true; } catch {}
        try this.r1(c, user, 2 ether, v, r, s) { d = true; } catch {}
        try this.r1(c, user, 1 ether, v == 27 ? 28 : 27, r, bytes32(0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141 - uint256(s))) { e = true; } catch {}
        try this.r1(c, thief, 1 ether, 0, bytes32(0), bytes32(0)) { f = true; } catch {}
        require(!a && !b && !d && !e && !f && user.balance == 1 ether && thief.balance == 0, "no replay, no theft, no malleability, no zero-address forgery"); }
    function test_normalUse() public { (I c, uint8 v, bytes32 r, bytes32 s) = _d(); this.r1(c, user, 1 ether, v, r, s); require(user.balance == 1 ether, "redeemed"); }
}
