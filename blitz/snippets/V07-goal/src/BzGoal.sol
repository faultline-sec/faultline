// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// A fundraiser. Once the goal is reached, anyone can send the money to the organiser.
contract BzGoal {
    uint256 public constant GOAL = 3 ether;
    address public immutable organiser = msg.sender;

    function donate() external payable {}

    function finish() external {
        require(address(this).balance == GOAL, "goal not reached");
        (bool ok, ) = payable(organiser).call{value: address(this).balance}("");
        require(ok, "payout failed");
    }
}
