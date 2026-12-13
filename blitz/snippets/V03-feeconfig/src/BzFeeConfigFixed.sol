// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Reference fix for BzFeeConfig.sol.
contract BzFeeConfigFixed {
    address public owner = msg.sender;
    address public feeTo = msg.sender;
    uint256 public feeBps = 30;

    function setFee(uint256 bps) external {
        require(msg.sender == owner, "owner only");
        require(bps <= 500, "fee too high");
        feeBps = bps;
    }

    function setFeeTo(address to) external {
        require(msg.sender == owner, "owner only");
        feeTo = to;
    }
}
