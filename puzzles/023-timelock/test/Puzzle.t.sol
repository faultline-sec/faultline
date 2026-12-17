// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;
import {Timelock} from "../src/Timelock.sol";
import {TimelockFixed} from "../src/TimelockFixed.sol";
interface Vm { function prank(address) external; function deal(address, uint256) external; function warp(uint256) external; }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface IT { function withdraw() external; function deposit() external payable; }
contract Puzzle023Test {
    address thief = address(0xBAD);
    receive() external payable {}
    function _deploy(bool f) internal returns (IT t) { vm.warp(1 days); t = f ? IT(address(new TimelockFixed{value: 5 ether}(30 days))) : IT(address(new Timelock{value: 5 ether}(30 days))); }
    function exploitExt(IT t) external { vm.warp(31 days + 1 days); vm.prank(thief); t.withdraw(); }
    function earlyExt(IT t) external { t.withdraw(); }
    function test_exploitWorksOnVulnerable() public { IT t = _deploy(false); this.exploitExt(t); require(thief.balance == 5 ether, "stranger took the savings"); }
    function test_exploitFailsOnFixed() public { IT t = _deploy(true); bool ok; try this.exploitExt(t) { ok = true; } catch {} require(!ok && thief.balance == 0, "stranger blocked"); IT t2 = _deploy(true); try this.earlyExt(t2) { ok = true; } catch {} require(!ok, "owner also waits"); }
    function _normal(IT t) internal { uint256 b = address(this).balance; vm.warp(32 days); t.withdraw(); require(address(this).balance == b + 5 ether, "owner withdrew"); }
    function test_normalUseVulnerable() public { _normal(_deploy(false)); }
    function test_normalUseFixed() public { _normal(_deploy(true)); }
}
