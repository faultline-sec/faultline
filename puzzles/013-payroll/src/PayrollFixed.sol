// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #013, reference fix. Compare with Payroll.sol.
///
contract PayrollFixed {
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
        (bool ok, ) = payable(msg.sender).call{value: amount}(""); require(ok, "send failed");
    }
}
