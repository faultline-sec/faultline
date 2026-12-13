// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Campaign T3-01: an English auction. Bid by adding to your deposit; outbid bidders can take their deposit back. The seller closes it and is paid the winning bid.
contract Auction {
    address public immutable seller = msg.sender;
    address public leader;
    uint256 public leadingBid;
    bool public closed;
    mapping(address => uint256) public deposits;

    function bid() external payable {
        require(!closed, "auction closed");
        deposits[msg.sender] += msg.value;
        require(deposits[msg.sender] > leadingBid, "bid more than the leader");
        leader = msg.sender;
        leadingBid = deposits[msg.sender];
    }

    function withdraw() external {
        uint256 amount = deposits[msg.sender];
        deposits[msg.sender] = 0;
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "withdraw failed");
    }

    function close() external {
        require(msg.sender == seller && !closed, "not allowed");
        closed = true;
        deposits[leader] = 0;
        (bool ok, ) = payable(seller).call{value: leadingBid}("");
        require(ok, "payout failed");
    }
}
