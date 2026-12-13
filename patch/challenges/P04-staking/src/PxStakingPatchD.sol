// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Candidate patch D for PxStaking.sol.
contract PxStakingPatchD {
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
        if (reward > rewardPot) reward = rewardPot;
        rewardPot -= reward;
        (bool ok, ) = payable(msg.sender).call{value: reward}("");
        require(ok, "claim failed");
    }
}
