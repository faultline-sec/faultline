// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Campaign T1-04, reference fix. Compare with FamilyWallet.sol.
contract FamilyWalletFixed {
    address public owner;

    constructor() payable {
        owner = msg.sender;
    }

    receive() external payable {}

    function send(address payable to, uint256 amount) external {
        require(msg.sender == owner, "not the owner");
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "send failed");
    }
}
