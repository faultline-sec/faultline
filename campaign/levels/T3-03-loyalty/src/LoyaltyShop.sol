// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Campaign T3-03: every purchase earns loyalty points (1 point = 1 wei) that can be cashed out. Purchases can be returned for a full refund.
contract LoyaltyShop {
    uint256 public constant PRICE = 1 ether;
    uint256 public constant REWARD = 0.05 ether;
    address public immutable owner = msg.sender;
    uint256 public sales;
    uint256 public loyaltyFund;
    mapping(address => uint256) public purchases;
    mapping(address => uint256) public points;

    constructor() payable {
        loyaltyFund = msg.value;
    }

    function buy() external payable {
        require(msg.value == PRICE, "wrong price");
        purchases[msg.sender] += 1;
        points[msg.sender] += REWARD;
        sales += PRICE;
    }

    function refund() external {
        require(purchases[msg.sender] > 0, "nothing to refund");
        purchases[msg.sender] -= 1;
        sales -= PRICE;
        (bool ok, ) = payable(msg.sender).call{value: PRICE}("");
        require(ok, "refund failed");
    }

    function redeem(uint256 amount) external {
        points[msg.sender] -= amount;
        loyaltyFund -= amount;
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "redeem failed");
    }

    function withdrawSales() external {
        require(msg.sender == owner, "not the owner");
        uint256 amount = sales;
        sales = 0;
        (bool ok, ) = payable(owner).call{value: amount}("");
        require(ok, "withdraw failed");
    }
}
