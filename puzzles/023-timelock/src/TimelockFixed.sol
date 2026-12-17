// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #023, reference fix. Compare with Timelock.sol.
contract TimelockFixed {
    address public immutable owner;
    uint256 public immutable unlockAt;

    constructor(uint256 lockFor) payable {
        owner = msg.sender;
        unlockAt = block.timestamp + lockFor;
    }

    function deposit() external payable {}

    function withdraw() external {
        require(msg.sender == owner && block.timestamp >= unlockAt, "not allowed yet");
        (bool ok, ) = payable(msg.sender).call{value: address(this).balance}("");
        require(ok, "withdraw failed");
    }
}
