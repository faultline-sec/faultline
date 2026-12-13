// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Campaign T2-03: buyers lock ETH for a seller. The buyer releases it on delivery, or takes it back after the deadline if nothing arrives.
contract Escrow {
    struct Deal {
        address buyer;
        address seller;
        uint256 amount;
        uint256 deadline;
        bool released;
        bool refunded;
    }

    Deal[] public deals;
    mapping(address => uint256) public credit;

    function open(address seller, uint256 timeout) external payable returns (uint256) {
        deals.push(Deal(msg.sender, seller, msg.value, block.timestamp + timeout, false, false));
        return deals.length - 1;
    }

    function release(uint256 id) external {
        Deal storage d = deals[id];
        require(msg.sender == d.buyer && !d.released, "not allowed");
        d.released = true;
        credit[d.seller] += d.amount;
    }

    function refund(uint256 id) external {
        Deal storage d = deals[id];
        require(msg.sender == d.buyer && !d.refunded && block.timestamp > d.deadline, "not allowed");
        d.refunded = true;
        credit[d.buyer] += d.amount;
    }

    function withdraw() external {
        uint256 amount = credit[msg.sender];
        credit[msg.sender] = 0;
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "withdraw failed");
    }
}
