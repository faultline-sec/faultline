// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// A minimal credit token with allowances.
contract BzCredits {
    mapping(address => uint256) public creditsOf;
    mapping(address => mapping(address => uint256)) public allowance;

    constructor() {
        creditsOf[msg.sender] = 1000;
    }

    function allow(address spender, uint256 amount) external {
        allowance[msg.sender][spender] = amount;
    }

    function moveFrom(address from, address to, uint256 amount) external {
        allowance[from][msg.sender] -= amount;
        creditsOf[from] -= amount;
        creditsOf[to] += amount;
    }
}
