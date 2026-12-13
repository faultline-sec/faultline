// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #014: a minimal token with approvals. You approved a DEX for 100 tokens...
contract Token {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    constructor(uint256 supply) {
        balanceOf[msg.sender] = supply;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(allowance[from][msg.sender] >= amount, "allowance exceeded");
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        return true;
    }
}
