// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Cookbook target: a vault that pays out before it updates its own records.
/// Teaching example only, deliberately broken. Never deploy.
contract PiggyBank {
    mapping(address => uint256) public balances;

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw() external {
        uint256 amount = balances[msg.sender];
        (bool ok,) = msg.sender.call{value: amount}("");
        require(ok, "send failed");
        balances[msg.sender] = 0;
    }
}
