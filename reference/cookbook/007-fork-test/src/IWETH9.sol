// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// The part of WETH9 (Ethereum mainnet) the fork template uses.
interface IWETH9 {
    function deposit() external payable;
    function withdraw(uint256 amount) external;
    function balanceOf(address who) external view returns (uint256);
    function totalSupply() external view returns (uint256);
}
