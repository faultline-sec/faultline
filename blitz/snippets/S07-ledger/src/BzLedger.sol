// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// The owner awards loyalty points, stored compactly as uint64.
contract BzLedger {
    address public immutable owner = msg.sender;
    mapping(address => uint64) public points;

    function award(address who, uint256 amount) external {
        require(msg.sender == owner, "owner only");
        require(amount <= type(uint64).max, "amount too large");
        points[who] += uint64(amount);
    }
}
