// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Campaign T1-04: a shared wallet; only the owner may send money out.
contract FamilyWallet {
    address public owner;

    constructor() payable {
        owner = msg.sender;
    }

    receive() external payable {}

    function send(address payable to, uint256 amount) external {
        require(tx.origin == owner, "not the owner");
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "send failed");
    }
}
