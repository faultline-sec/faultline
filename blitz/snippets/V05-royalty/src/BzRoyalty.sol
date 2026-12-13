// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// A marketplace ledger in whole credits. Every sale pays the artist a 5% royalty.
contract BzRoyalty {
    uint256 public constant ROYALTY_PERCENT = 5;
    address public immutable market = msg.sender;
    mapping(address => uint256) public credits;

    function recordSale(address artist, address seller, uint256 price) external {
        require(msg.sender == market, "market only");
        uint256 royalty = price / 100 * ROYALTY_PERCENT;
        credits[artist] += royalty;
        credits[seller] += price - royalty;
    }
}
