// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Template scenario for the v2 challenge convention. Not a published challenge.
contract TipJar {
    address public owner = msg.sender;

    function tip() external payable {}

    function setOwner(address next) external {
        owner = next;
    }

    function collect() external {
        require(msg.sender == owner, "not owner");
        (bool ok,) = owner.call{value: address(this).balance}("");
        require(ok, "send failed");
    }
}
