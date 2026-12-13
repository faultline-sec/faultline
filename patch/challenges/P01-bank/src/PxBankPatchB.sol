// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Candidate patch B for PxBank.sol.
contract PxBankPatchB {
    mapping(address => uint256) public balances;

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw() external {
        uint256 amount = balances[msg.sender];
        payable(msg.sender).transfer(amount);
        balances[msg.sender] = 0;
    }
}
