// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;
import {Cheques} from "../src/Cheques.sol";
import {ChequesFixed} from "../src/ChequesFixed.sol";
interface Vm { function prank(address) external; function deal(address, uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface IC { function cash(address payable, uint256, uint256, uint8, bytes32, bytes32) external; }
contract Puzzle017Test {
    uint256 pk = 0xC0FFEE; address payable bob = payable(address(0xB0B));
    uint256 constant N = 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141; // secp256k1 order
    function _deploy(bool f) internal returns (IC c) { c = f ? IC(payable(address(new ChequesFixed(vm.addr(pk))))) : IC(payable(address(new Cheques(vm.addr(pk))))); vm.deal(address(c), 10 ether); }
    function _sig(IC c, uint256 nonce) internal returns (uint8 v, bytes32 r, bytes32 s) { (v, r, s) = vm.sign(pk, keccak256(abi.encodePacked(address(c), block.chainid, bob, uint256(1 ether), nonce))); }
    // cash once, then cash again with the "flipped" twin of the same signature: (v', r, n - s)
    function _exploit(IC c) internal { (uint8 v, bytes32 r, bytes32 s) = _sig(c, 1); c.cash(bob, 1 ether, 1, v, r, s); try c.cash(bob, 1 ether, 1, v == 27 ? 28 : 27, r, bytes32(N - uint256(s))) {} catch {} }
    function test_exploitWorksOnVulnerable() public { IC c = _deploy(false); _exploit(c); require(bob.balance == 2 ether, "one cheque cashed twice"); }
    function test_exploitFailsOnFixed() public { IC c = _deploy(true); _exploit(c); require(bob.balance == 1 ether, "cashed once"); }
    function _normal(IC c) internal { (uint8 v, bytes32 r, bytes32 s) = _sig(c, 7); c.cash(bob, 1 ether, 7, v, r, s); (v, r, s) = _sig(c, 8); c.cash(bob, 1 ether, 8, v, r, s); require(bob.balance == 2 ether, "two different cheques"); }
    function test_normalUseVulnerable() public { _normal(_deploy(false)); }
    function test_normalUseFixed() public { _normal(_deploy(true)); }
}
