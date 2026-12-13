// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// A treasury. The owner can hand ownership to someone else, and only the owner can sweep the funds.
contract PxTreasury {
    address public owner;

    constructor() payable {
        owner = msg.sender;
    }

    function setOwner(address newOwner) external {
        owner = newOwner;
    }

    function sweep() external {
        require(msg.sender == owner, "not the owner");
        (bool ok, ) = payable(owner).call{value: address(this).balance}("");
        require(ok, "sweep failed");
    }
}
