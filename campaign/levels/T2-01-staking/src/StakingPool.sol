// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Campaign T2-01: stake ETH and earn 10% a year, paid from a reward pot.
contract StakingPool {
    uint256 public constant APR_BPS = 1000;
    uint256 public rewardPot;
    mapping(address => uint256) public staked;
    mapping(address => uint256) public lastUpdate;
    mapping(address => uint256) public earned;

    constructor() payable {
        rewardPot = msg.value;
    }

    function pending(address user) public view returns (uint256) {
        return staked[user] * APR_BPS * (block.timestamp - lastUpdate[user]) / (10_000 * 365 days);
    }

    function _settle(address user) internal {
        earned[user] += pending(user);
        lastUpdate[user] = block.timestamp;
    }

    function stake() external payable {
        if (lastUpdate[msg.sender] == 0) lastUpdate[msg.sender] = block.timestamp;
        staked[msg.sender] += msg.value;
    }

    function unstake(uint256 amount) external {
        _settle(msg.sender);
        staked[msg.sender] -= amount;
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "unstake failed");
    }

    function claim() external {
        _settle(msg.sender);
        uint256 reward = earned[msg.sender];
        earned[msg.sender] = 0;
        rewardPot -= reward;
        (bool ok, ) = payable(msg.sender).call{value: reward}("");
        require(ok, "claim failed");
    }
}
