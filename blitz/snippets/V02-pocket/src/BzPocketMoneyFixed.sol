// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Reference fix for BzPocketMoney.sol.
contract BzPocketMoneyFixed {
    address public parent = msg.sender;

    receive() external payable {}

    function give(address payable kid, uint256 amount) external {
        require(msg.sender == parent, "parent only");
        (bool ok, ) = kid.call{value: amount}("");
        require(ok, "send failed");
    }
}
