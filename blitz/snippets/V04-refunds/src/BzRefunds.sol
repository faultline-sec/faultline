// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Refunds are credited to customers, who collect them here.
contract BzRefunds {
    mapping(address => uint256) public owed;

    function credit(address customer) external payable {
        owed[customer] += msg.value;
    }

    function collect() external {
        uint256 amount = owed[msg.sender];
        owed[msg.sender] = 0;
        payable(msg.sender).send(amount);
    }
}
