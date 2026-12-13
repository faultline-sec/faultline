// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #013: the employer credits salaries; employees withdraw them.
/// Many employees use smart-contract wallets.
contract Payroll {
    address public immutable employer;
    mapping(address => uint256) public owed;

    constructor() {
        employer = msg.sender;
    }

    function credit(address employee) external payable {
        require(msg.sender == employer, "not employer");
        owed[employee] += msg.value;
    }

    function withdraw() external {
        uint256 amount = owed[msg.sender];
        owed[msg.sender] = 0;
        payable(msg.sender).send(amount);
    }
}
