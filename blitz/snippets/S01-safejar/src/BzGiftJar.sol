// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// A tip jar: anyone can tip an address, and each address collects its own tips.
contract BzGiftJar {
    mapping(address => uint256) public tips;

    function tip(address to) external payable {
        tips[to] += msg.value;
    }

    function collect() external {
        uint256 amount = tips[msg.sender];
        tips[msg.sender] = 0;
        (bool ok, ) = msg.sender.call{value: amount}("");
        require(ok, "collect failed");
    }
}
