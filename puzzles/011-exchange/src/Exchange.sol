// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #011: a toy exchange charging a 0.30% fee on every swap.
contract Exchange {
    uint256 public constant FEE_BPS = 30;
    uint256 public feesCollected;

    function swap() external payable returns (uint256 out) {
        uint256 fee = msg.value / 10_000 * FEE_BPS;
        feesCollected += fee;
        out = msg.value - fee;
        payable(msg.sender).transfer(out);
    }
}
