// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Ownership moves in two steps: the owner offers it, the new owner accepts.
contract BzHandover {
    address public owner = msg.sender;
    address public pendingOwner;

    function offer(address to) external {
        require(msg.sender == owner, "owner only");
        pendingOwner = to;
    }

    function accept() external {
        require(msg.sender == pendingOwner, "not offered to you");
        owner = msg.sender;
        pendingOwner = address(0);
    }
}
