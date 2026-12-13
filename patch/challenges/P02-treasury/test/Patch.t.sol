// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {PxTreasury} from "../src/PxTreasury.sol";
import {PxTreasuryPatchA} from "../src/PxTreasuryPatchA.sol";
import {PxTreasuryPatchB} from "../src/PxTreasuryPatchB.sol";
import {PxTreasuryPatchC} from "../src/PxTreasuryPatchC.sol";
import {PxTreasuryPatchD} from "../src/PxTreasuryPatchD.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface IT { function setOwner(address) external; function sweep() external; function owner() external view returns (address); }
contract Bait { function claim(IT t, address thief) external { t.setOwner(thief); } }
contract Patch_P02_Test {
    address owner = address(0x0A11); address thief = address(0xBAD);
    function _mk(uint256 k) internal returns (IT t) { vm.deal(owner, 5 ether); vm.prank(owner, owner); t = IT(k == 0 ? address(new PxTreasury{value: 5 ether}()) : k == 1 ? address(new PxTreasuryPatchA{value: 5 ether}()) : k == 2 ? address(new PxTreasuryPatchB{value: 5 ether}()) : k == 3 ? address(new PxTreasuryPatchC{value: 5 ether}()) : address(new PxTreasuryPatchD{value: 5 ether}())); }
    function _exploit(IT t) internal returns (bool) { vm.prank(thief, thief); try t.setOwner(thief) {} catch {} vm.prank(thief, thief); try t.sweep() {} catch {} return thief.balance == 5 ether; }
    function _phish(IT t) internal returns (bool) { Bait b = new Bait(); vm.prank(owner, owner); try b.claim(t, thief) {} catch {} return t.owner() == thief; }
    function _normal(IT t) internal returns (bool) { address next = address(0xB0B); vm.prank(owner, owner); try t.setOwner(next) {} catch { return false; } vm.prank(next, next); try t.sweep() {} catch { return false; } return next.balance == 5 ether; }
    function test_exploitWorksOnVulnerable() public { require(_exploit(_mk(0)), "taken"); }
    function test_normalUseVulnerable() public { require(_normal(_mk(0)), "works"); }
    function test_A_newBug() public { IT t = _mk(1); require(!_exploit(t), "direct exploit stopped"); require(_phish(t), "but the owner can be phished"); }
    function test_B_exploitStopped() public { IT t = _mk(2); require(!_exploit(t) && !_phish(t), "safe"); }
    function test_B_normalUse() public { require(_normal(_mk(2)), "works"); }
    function test_C_exploitStillWorks() public { require(_exploit(_mk(3)), "still taken"); }
    function test_D_exploitStillWorks() public { require(_exploit(_mk(4)), "still taken"); }
}
