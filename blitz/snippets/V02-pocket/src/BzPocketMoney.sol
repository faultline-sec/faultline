// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Only the parent may hand out pocket money from this wallet.
contract BzPocketMoney {
    address public parent = msg.sender;

    receive() external payable {}

    function give(address payable kid, uint256 amount) external {
        require(tx.origin == parent, "parent only");
        (bool ok, ) = kid.call{value: amount}("");
        require(ok, "send failed");
    }
}
