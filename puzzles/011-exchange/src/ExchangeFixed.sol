// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #011, reference fix. Compare with Exchange.sol.
contract ExchangeFixed {
    uint256 public constant FEE_BPS = 30;
    uint256 public feesCollected;

    function swap() external payable returns (uint256 out) {
        uint256 fee = (msg.value * FEE_BPS + 9_999) / 10_000;
        feesCollected += fee;
        out = msg.value - fee;
        payable(msg.sender).transfer(out);
    }
}
