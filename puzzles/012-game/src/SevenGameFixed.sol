// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #012, reference fix. Compare with SevenGame.sol.
contract SevenGameFixed {
    uint256 public constant TARGET = 7 ether;
    uint256 public deposited;
    address public winner;

    function play() external payable {
        require(msg.value == 1 ether, "1 ETH only");
        require(winner == address(0), "game over");
        deposited += msg.value;
        uint256 total = deposited;
        require(total <= TARGET, "game over");
        if (total == TARGET) winner = msg.sender;
    }

    function claim() external {
        require(msg.sender == winner, "not the winner");
        payable(msg.sender).transfer(address(this).balance);
    }
}
