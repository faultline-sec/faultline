// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #012: players deposit exactly 1 ETH each. The 7th deposit wins the pot.
contract SevenGame {
    uint256 public constant TARGET = 7 ether;
    address public winner;

    function play() external payable {
        require(msg.value == 1 ether, "1 ETH only");
        require(winner == address(0), "game over");
        uint256 total = address(this).balance;
        require(total <= TARGET, "game over");
        if (total == TARGET) winner = msg.sender;
    }

    function claim() external {
        require(msg.sender == winner, "not the winner");
        payable(msg.sender).transfer(address(this).balance);
    }
}
