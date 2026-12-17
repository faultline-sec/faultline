// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #025: a savings bank for ERC-20 tokens, including tokens that keep a fee on every transfer.
interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function balanceOf(address who) external view returns (uint256);
}

contract TokenBank {
    IERC20 public immutable token;
    mapping(address => uint256) public balanceOf;

    constructor(IERC20 t) {
        token = t;
    }

    function deposit(uint256 amount) external {
        require(token.transferFrom(msg.sender, address(this), amount), "transfer failed");
        balanceOf[msg.sender] += amount;
    }

    function withdraw(uint256 amount) external {
        balanceOf[msg.sender] -= amount;
        require(token.transfer(msg.sender, amount), "transfer failed");
    }
}
