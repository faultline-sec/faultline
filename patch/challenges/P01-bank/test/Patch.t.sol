// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {PxBank} from "../src/PxBank.sol";
import {PxBankPatchA} from "../src/PxBankPatchA.sol";
import {PxBankPatchB} from "../src/PxBankPatchB.sol";
import {PxBankPatchC} from "../src/PxBankPatchC.sol";
import {PxBankPatchD} from "../src/PxBankPatchD.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface IB { function deposit() external payable; function withdraw() external; }
contract Thief { IB b; constructor(IB _b) { b = _b; } function go() external payable { b.deposit{value: msg.value}(); b.withdraw(); } receive() external payable { if (address(b).balance >= 1 ether) b.withdraw(); } }
contract SmartWallet { uint256 public received; function run(IB b) external payable { b.deposit{value: msg.value}(); b.withdraw(); } receive() external payable { received += msg.value; } }
contract Patch_P01_Test {
    function _mk(uint256 k) internal returns (IB b) { b = IB(k == 0 ? address(new PxBank()) : k == 1 ? address(new PxBankPatchA()) : k == 2 ? address(new PxBankPatchB()) : k == 3 ? address(new PxBankPatchC()) : address(new PxBankPatchD())); address v = address(0xA11CE); vm.deal(v, 5 ether); vm.prank(v); b.deposit{value: 5 ether}(); }
    function _exploit(IB b) internal returns (bool) { Thief t = new Thief(b); try t.go{value: 1 ether}() {} catch {} return address(b).balance < 5 ether; }
    function _eoa(IB b) internal returns (bool) { address u = address(0xB0B); vm.deal(u, 2 ether); vm.prank(u); b.deposit{value: 2 ether}(); vm.prank(u); try b.withdraw() {} catch { return false; } return u.balance == 2 ether; }
    function _wallet(IB b) internal returns (bool) { SmartWallet w = new SmartWallet(); try w.run{value: 1 ether}(b) {} catch { return false; } return address(w).balance == 1 ether; }
    function test_exploitWorksOnVulnerable() public { require(_exploit(_mk(0)), "drained"); }
    function test_normalUseVulnerable() public { IB b = _mk(0); require(_eoa(b) && _wallet(b), "works"); }
    function test_A_exploitStillWorks() public { require(_exploit(_mk(1)), "still drained"); }
    function test_B_breaksHonestUse() public { IB b = _mk(2); require(!_exploit(b), "exploit stopped"); require(_eoa(b) && !_wallet(b), "smart wallets locked out"); }
    function test_C_exploitStopped() public { require(!_exploit(_mk(3)), "safe"); }
    function test_C_normalUse() public { IB b = _mk(3); require(_eoa(b) && _wallet(b), "works"); }
    function test_D_exploitStillWorks() public { require(_exploit(_mk(4)), "still drained"); }
}
