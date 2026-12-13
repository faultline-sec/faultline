// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #015: a vault that stores balances as uint64 to save gas.
contract PackedVault {
    mapping(address => uint64) public balances;

    function deposit() external payable {
        require(msg.value <= type(uint64).max, "too large");
        balances[msg.sender] += uint64(msg.value);
    }

    function withdraw(uint256 amount) external {
        require(uint64(amount) <= balances[msg.sender], "insufficient balance");
        balances[msg.sender] -= uint64(amount);
        payable(msg.sender).transfer(amount);
    }
}
