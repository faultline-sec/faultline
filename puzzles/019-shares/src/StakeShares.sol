// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #019: a staking receipt token. 1 share per wei staked, burned when you unstake.
contract StakeShares {
    mapping(address => uint256) public sharesOf;
    uint256 public totalShares;

    function stake() external payable {
        _mint(msg.sender, msg.value);
    }

    function unstake(uint256 shares) external {
        require(sharesOf[msg.sender] >= shares, "insufficient shares");
        uint256 amount = shares;
        sharesOf[msg.sender] -= shares;
        totalShares -= shares;
        payable(msg.sender).transfer(amount);
    }

    function _mint(address to, uint256 shares) public {
        sharesOf[to] += shares;
        totalShares += shares;
    }
}
