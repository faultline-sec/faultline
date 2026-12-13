// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {PxShop} from "../src/PxShop.sol";
import {PxShopPatchA} from "../src/PxShopPatchA.sol";
import {PxShopPatchB} from "../src/PxShopPatchB.sol";
import {PxShopPatchC} from "../src/PxShopPatchC.sol";
import {PxShopPatchD} from "../src/PxShopPatchD.sol";
interface Vm { function prank(address) external; function prank(address, address) external; function deal(address, uint256) external; function warp(uint256) external; function addr(uint256) external returns (address); function sign(uint256, bytes32) external returns (uint8, bytes32, bytes32); }
Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
interface IS { function buy(uint256) external payable; function sell(uint256) external; }
contract Patch_P03_Test {
    receive() external payable {}
    function _mk(uint256 k) internal returns (IS s) { s = IS(k == 0 ? address(new PxShop{value: 1 ether}()) : k == 1 ? address(new PxShopPatchA{value: 1 ether}()) : k == 2 ? address(new PxShopPatchB{value: 1 ether}()) : k == 3 ? address(new PxShopPatchC{value: 1 ether}()) : address(new PxShopPatchD{value: 1 ether}())); }
    function loop(IS s, uint256 unit, uint256 pay, uint256 sellUnit) external { for (uint256 i; i < 600; i++) s.buy{value: pay}(unit); for (uint256 i; i < 600 * unit / sellUnit; i++) s.sell(sellUnit); }
    function _profit(IS s, uint256 unit, uint256 pay, uint256 sellUnit) internal returns (bool) { uint256 b = address(this).balance; try this.loop(s, unit, pay, sellUnit) {} catch {} return address(this).balance > b; }
    function _anyProfit(IS s) internal returns (bool) { return _profit(s, 1, 0, 600) || _profit(s, 3, 1, 1800) || _profit(s, 2, 1, 1) || _profit(s, 1, 1, 1) || _profit(s, 3, 2, 1); }
    function _normal(IS s) internal returns (bool) { try s.buy{value: 1 ether}(2e18) {} catch { return false; } try s.buy{value: 0.25 ether}(5e17) {} catch { return false; } uint256 b = address(this).balance; try s.sell(1e18) {} catch { return false; } return address(this).balance == b + 0.5 ether; }
    function test_exploitWorksOnVulnerable() public { require(_profit(_mk(0), 1, 0, 600), "free units sold for ETH"); }
    function test_normalUseVulnerable() public { require(_normal(_mk(0)), "works"); }
    function test_A_breaksHonestUse() public { IS s = _mk(1); require(!_anyProfit(s), "rounding exploit stopped"); require(!_normal(s), "half a token can no longer be bought"); }
    function test_B_exploitStopped() public { require(!_anyProfit(_mk(2)), "no profitable loop"); }
    function test_B_normalUse() public { require(_normal(_mk(2)), "works"); }
    function test_C_exploitStillWorks() public { IS s = _mk(3); require(!_profit(s, 1, 0, 600), "1-unit loop stopped"); require(_profit(s, 3, 1, 1800), "3-unit loop still profits"); }
    function test_D_newBug() public { IS s = _mk(4); require(!_profit(s, 1, 0, 600), "free buys stopped"); require(_profit(s, 2, 1, 1), "sell() now leaks"); }
}
