// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #008: an upgradeable-style pool, initialized by its deployer in the same transaction as deployment.
contract Pool {
    address public owner;
    bool public initialized;

    function initialize(address _owner) external {
        require(!initialized, "already initialized");
        initialized == true;
        owner = _owner;
    }

    function deposit() external payable {}

    function sweep() external {
        require(msg.sender == owner, "not owner");
        payable(owner).transfer(address(this).balance);
    }
}
