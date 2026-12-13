// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Payments pass through and a 0.25% fee is kept for the owner.
contract BzToll {
    uint256 public constant FEE_BPS = 25;
    address public immutable owner = msg.sender;
    mapping(address => uint256) public owed;

    function pay(address to) external payable {
        uint256 fee = (msg.value * FEE_BPS + 9_999) / 10_000;
        owed[owner] += fee;
        owed[to] += msg.value - fee;
    }

    function withdraw() external {
        uint256 amount = owed[msg.sender];
        owed[msg.sender] = 0;
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "withdraw failed");
    }
}
