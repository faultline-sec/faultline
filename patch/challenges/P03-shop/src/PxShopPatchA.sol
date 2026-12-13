// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Candidate patch A for PxShop.sol.
contract PxShopPatchA {
    uint256 public constant PRICE = 0.5 ether;
    mapping(address => uint256) public tokensOf;

    constructor() payable {}

    function buy(uint256 amount) external payable {
        require(amount % 1e18 == 0, "whole tokens only");
        uint256 cost = amount * PRICE / 1e18;
        require(msg.value == cost, "wrong payment");
        tokensOf[msg.sender] += amount;
    }

    function sell(uint256 amount) external {
        tokensOf[msg.sender] -= amount;
        uint256 payout = amount * PRICE / 1e18;
        (bool ok, ) = payable(msg.sender).call{value: payout}("");
        require(ok, "payout failed");
    }
}
