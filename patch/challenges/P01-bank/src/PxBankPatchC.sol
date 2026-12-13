// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Candidate patch C for PxBank.sol.
contract PxBankPatchC {
    mapping(address => uint256) public balances;

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw() external {
        uint256 amount = balances[msg.sender];
        balances[msg.sender] = 0;
        (bool ok, ) = msg.sender.call{value: amount}("");
        require(ok, "transfer failed");
    }
}
