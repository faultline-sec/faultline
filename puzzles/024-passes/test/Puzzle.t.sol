// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;
import {PassList} from "../src/PassList.sol";
import {PassListFixed} from "../src/PassListFixed.sol";
interface Vm { function prank(address) external; function deal(address, uint256) external; function warp(uint256) external; }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface IL { function buy() external payable; function purge() external; function isListed(address) external view returns (bool); }
contract Puzzle024Test {
    address a = address(0xA11CE); address b = address(0xB0B); address c = address(0xCA401);
    function _buy(IL l, address w) internal { vm.deal(w, 1 ether); vm.prank(w); l.buy{value: 1 ether}(); }
    function _deploy(bool f) internal returns (IL l) { vm.warp(1 days); l = f ? IL(address(new PassListFixed())) : IL(address(new PassList())); }
    function _exploit(IL l) internal { _buy(l, a); _buy(l, b); vm.warp(40 days); l.purge(); }
    function test_exploitWorksOnVulnerable() public { IL l = _deploy(false); _exploit(l); require(!l.isListed(a) && l.isListed(b), "expired pass survives the purge"); }
    function test_exploitFailsOnFixed() public { IL l = _deploy(true); _exploit(l); require(!l.isListed(a) && !l.isListed(b), "all expired passes removed"); }
    function _normal(IL l) internal { _buy(l, a); vm.warp(20 days); _buy(l, b); _buy(l, c); l.purge(); require(l.isListed(a) && l.isListed(b) && l.isListed(c), "valid passes stay"); vm.warp(35 days); l.purge(); require(!l.isListed(a) && l.isListed(b) && l.isListed(c), "only the expired one goes"); }
    function test_normalUseVulnerable() public { _normal(_deploy(false)); }
    function test_normalUseFixed() public { _normal(_deploy(true)); }
}
