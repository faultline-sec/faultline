// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Candidate patch B for PxTreasury.sol.
contract PxTreasuryPatchB {
    address public owner;

    constructor() payable {
        owner = msg.sender;
    }

    function setOwner(address newOwner) external {
        require(msg.sender == owner, "not the owner");
        owner = newOwner;
    }

    function sweep() external {
        require(msg.sender == owner, "not the owner");
        (bool ok, ) = payable(owner).call{value: address(this).balance}("");
        require(ok, "sweep failed");
    }
}
