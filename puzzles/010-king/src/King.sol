// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #010: pay more than the current king to take the throne.
/// The previous king gets their money back.
contract King {
    address public king;
    uint256 public prize;

    function claimThrone() external payable {
        require(msg.value > prize, "pay more");
        address previous = king;
        uint256 refund = prize;
        king = msg.sender;
        prize = msg.value;
        if (previous != address(0)) {
            (bool ok, ) = payable(previous).call{value: refund}("");
            require(ok, "refund failed");
        }
    }
}
