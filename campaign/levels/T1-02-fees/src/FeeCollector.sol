// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Campaign T1-02: sellers get paid through this contract; it keeps a small fee for the owner.
contract FeeCollector {
    address public owner;
    uint256 public feeBps = 100;
    mapping(address => uint256) public sellerBalance;

    modifier onlyOwner() {
        require(msg.sender == owner, "not the owner");
        _;
    }

    constructor() {
        owner = msg.sender;
    }

    function setFee(uint256 bps) external onlyOwner {
        require(bps <= 1000, "fee too high");
        feeBps = bps;
    }

    function pay(address seller) external payable {
        uint256 fee = msg.value * feeBps / 10_000;
        sellerBalance[seller] += msg.value - fee;
    }

    function withdrawSales() external {
        uint256 amount = sellerBalance[msg.sender];
        sellerBalance[msg.sender] = 0;
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "withdraw failed");
    }

    function withdrawFees(uint256 amount) external {
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "withdraw failed");
    }
}
