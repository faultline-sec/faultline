// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Reference fix for BzRefunds.sol.
contract BzRefundsFixed {
    mapping(address => uint256) public owed;

    function credit(address customer) external payable {
        owed[customer] += msg.value;
    }

    function collect() external {
        uint256 amount = owed[msg.sender];
        owed[msg.sender] = 0;
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "refund failed");
    }
}
