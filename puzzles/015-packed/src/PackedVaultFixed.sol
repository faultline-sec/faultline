// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #015, reference fix. Compare with PackedVault.sol.
contract PackedVaultFixed {
    mapping(address => uint64) public balances;

    function deposit() external payable {
        require(msg.value <= type(uint64).max, "too large");
        balances[msg.sender] += uint64(msg.value);
    }

    function withdraw(uint256 amount) external {
        require(amount <= balances[msg.sender], "insufficient balance");
        balances[msg.sender] -= uint64(amount);
        payable(msg.sender).transfer(amount);
    }
}
