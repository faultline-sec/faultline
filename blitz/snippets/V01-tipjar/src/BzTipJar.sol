// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// A tip jar: anyone can tip an address, and each address collects its own tips.
contract BzTipJar {
    mapping(address => uint256) public tips;

    function tip(address to) external payable {
        tips[to] += msg.value;
    }

    function collect() external {
        (bool ok, ) = msg.sender.call{value: tips[msg.sender]}("");
        require(ok, "collect failed");
        tips[msg.sender] = 0;
    }
}
