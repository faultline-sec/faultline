// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #025, reference fix. Compare with TokenBank.sol.
interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function balanceOf(address who) external view returns (uint256);
}

contract TokenBankFixed {
    IERC20 public immutable token;
    mapping(address => uint256) public balanceOf;

    constructor(IERC20 t) {
        token = t;
    }

    function deposit(uint256 amount) external {
        uint256 before = token.balanceOf(address(this));
        require(token.transferFrom(msg.sender, address(this), amount), "transfer failed");
        balanceOf[msg.sender] += token.balanceOf(address(this)) - before;
    }

    function withdraw(uint256 amount) external {
        balanceOf[msg.sender] -= amount;
        require(token.transfer(msg.sender, amount), "transfer failed");
    }
}
