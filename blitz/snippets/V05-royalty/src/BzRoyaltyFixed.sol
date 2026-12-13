// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Reference fix for BzRoyalty.sol.
contract BzRoyaltyFixed {
    uint256 public constant ROYALTY_PERCENT = 5;
    address public immutable market = msg.sender;
    mapping(address => uint256) public credits;

    function recordSale(address artist, address seller, uint256 price) external {
        require(msg.sender == market, "market only");
        uint256 royalty = price * ROYALTY_PERCENT / 100;
        credits[artist] += royalty;
        credits[seller] += price - royalty;
    }
}
