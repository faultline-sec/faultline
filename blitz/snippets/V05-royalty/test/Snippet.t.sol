// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {BzRoyalty} from "../src/BzRoyalty.sol";
import {BzRoyaltyFixed} from "../src/BzRoyaltyFixed.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface I { function recordSale(address, address, uint256) external; function credits(address) external view returns (uint256); }
contract Blitz_V05_Test {
    address artist = address(0xA27); address seller = address(0x5E11);
    function _d(bool f) internal returns (I r) { r = f ? I(address(new BzRoyaltyFixed())) : I(address(new BzRoyalty())); }
    function test_exploitWorksOnVulnerable() public { I r = _d(false); for (uint256 i; i < 10; i++) r.recordSale(artist, seller, 99); require(r.credits(artist) == 0 && r.credits(seller) == 990, "990 credits of sales, no royalty"); }
    function test_exploitFailsOnFixed() public { I r = _d(true); for (uint256 i; i < 10; i++) r.recordSale(artist, seller, 99); require(r.credits(artist) == 40, "royalty paid"); }
    function _n(I r) internal { r.recordSale(artist, seller, 200); require(r.credits(artist) == 10 && r.credits(seller) == 190, "5%"); }
    function test_normalUseVulnerable() public { _n(_d(false)); }
    function test_normalUseFixed() public { _n(_d(true)); }
}
