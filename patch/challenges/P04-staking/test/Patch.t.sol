// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {PxStaking} from "../src/PxStaking.sol";
import {PxStakingPatchA} from "../src/PxStakingPatchA.sol";
import {PxStakingPatchB} from "../src/PxStakingPatchB.sol";
import {PxStakingPatchC} from "../src/PxStakingPatchC.sol";
import {PxStakingPatchD} from "../src/PxStakingPatchD.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface IK { function stake() external payable; function unstake(uint256) external; function claim() external; }
contract Patch_P04_Test {
    address thief = address(0xBAD); address alice = address(0xA11CE);
    function _mk(uint256 k) internal returns (IK s) { vm.warp(10 days); s = IK(k == 0 ? address(new PxStaking{value: 20 ether}()) : k == 1 ? address(new PxStakingPatchA{value: 20 ether}()) : k == 2 ? address(new PxStakingPatchB{value: 20 ether}()) : k == 3 ? address(new PxStakingPatchC{value: 20 ether}()) : address(new PxStakingPatchD{value: 20 ether}())); }
    function _exploit(IK s) internal returns (bool) { vm.deal(thief, 100 ether + 1); vm.prank(thief); s.stake{value: 1}(); vm.warp(10 days + 365 days); vm.prank(thief); s.stake{value: 100 ether}(); vm.prank(thief); try s.claim() {} catch {} return thief.balance >= 9 ether; }
    function _normal(IK s) internal returns (bool) { vm.deal(alice, 10 ether + 1); vm.prank(alice); s.stake{value: 10 ether}(); vm.warp(10 days + 365 days); vm.prank(alice); s.stake{value: 1}(); vm.prank(alice); try s.claim() {} catch { return false; } if (alice.balance != 1 ether) return false; vm.prank(alice); try s.unstake(10 ether + 1) {} catch { return false; } return alice.balance == 11 ether + 1; }
    function test_exploitWorksOnVulnerable() public { require(_exploit(_mk(0)), "a year of rewards on a new stake"); }
    function test_normalUseVulnerable() public { require(_normal(_mk(0)), "works"); }
    function test_A_exploitStopped() public { require(!_exploit(_mk(1)), "safe"); }
    function test_A_normalUse() public { require(_normal(_mk(1)), "works"); }
    function test_B_breaksHonestUse() public { require(!_exploit(_mk(2)), "exploit stopped"); require(!_normal(_mk(2)), "a top-up wipes a year of honest rewards"); }
    function test_C_exploitStillWorks() public { require(_exploit(_mk(3)), "still pays"); }
    function test_D_exploitStillWorks() public { require(_exploit(_mk(4)), "still pays"); }
}
