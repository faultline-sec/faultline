// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Candidate patch C for PxShop.sol.
contract PxShopPatchC {
    uint256 public constant PRICE = 0.5 ether;
    mapping(address => uint256) public tokensOf;

    constructor() payable {}

    function buy(uint256 amount) external payable {
        uint256 cost = amount * PRICE / 1e18;
        require(cost > 0, "amount too small");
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
