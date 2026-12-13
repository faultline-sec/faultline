// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #010, reference fix. Compare with King.sol.
///
contract KingFixed {
    address public king;
    uint256 public prize;
    mapping(address => uint256) public pendingRefunds;

    function claimThrone() external payable {
        require(msg.value > prize, "pay more");
        address previous = king;
        uint256 refund = prize;
        king = msg.sender;
        prize = msg.value;
        if (previous != address(0)) {
            (bool ok, ) = payable(previous).call{value: refund, gas: 30_000}("");
            if (!ok) pendingRefunds[previous] += refund;
        }
    }

    function withdrawRefund() external {
        uint256 amount = pendingRefunds[msg.sender];
        pendingRefunds[msg.sender] = 0;
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "withdraw failed");
    }
}
