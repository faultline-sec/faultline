// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;
import {Token} from "../src/Token.sol";
import {TokenFixed} from "../src/TokenFixed.sol";
interface Vm { function prank(address) external; function deal(address, uint256) external; }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface IT { function approve(address, uint256) external returns (bool); function transferFrom(address, address, uint256) external returns (bool); function balanceOf(address) external view returns (uint256); }
contract Puzzle014Test {
    address dex = address(0xDE7);
    function _deploy(bool f) internal returns (IT t) { t = f ? IT(address(new TokenFixed(1000))) : IT(address(new Token(1000))); t.approve(dex, 100); }
    // the approved spender keeps pulling 100 at a time
    function _exploit(IT t) internal { for (uint i; i < 10; i++) { vm.prank(dex); try t.transferFrom(address(this), dex, 100) {} catch { break; } } }
    function test_exploitWorksOnVulnerable() public { IT t = _deploy(false); _exploit(t); require(t.balanceOf(dex) == 1000, "took everything, not 100"); }
    function test_exploitFailsOnFixed() public { IT t = _deploy(true); _exploit(t); require(t.balanceOf(dex) == 100, "only the approved 100"); }
    function _normal(IT t) internal { vm.prank(dex); t.transferFrom(address(this), address(0xB0B), 60); require(t.balanceOf(address(0xB0B)) == 60 && t.balanceOf(address(this)) == 940, "ok"); }
    function test_normalUseVulnerable() public { _normal(_deploy(false)); }
    function test_normalUseFixed() public { _normal(_deploy(true)); }
}
