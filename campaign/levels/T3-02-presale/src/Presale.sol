// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Campaign T3-02: spots in a presale. The price rises with every spot sold; buyers may return their spot for a full refund of what they paid, until the owner finalizes.
contract Presale {
    uint256 public constant BASE = 0.01 ether;
    uint256 public constant STEP = 0.001 ether;
    address public immutable owner = msg.sender;
    uint256 public sold;
    bool public finalized;
    mapping(address => bool) public hasSpot;

    function price() public view returns (uint256) {
        return BASE + sold * STEP;
    }

    function buy() external payable {
        require(!finalized && !hasSpot[msg.sender], "not available");
        require(msg.value == price(), "wrong price");
        hasSpot[msg.sender] = true;
        sold += 1;
    }

    function refund() external {
        require(!finalized && hasSpot[msg.sender], "no refundable spot");
        hasSpot[msg.sender] = false;
        sold -= 1;
        (bool ok, ) = payable(msg.sender).call{value: price()}("");
        require(ok, "refund failed");
    }

    function finalize() external {
        require(msg.sender == owner && !finalized, "not allowed");
        finalized = true;
        (bool ok, ) = payable(owner).call{value: address(this).balance}("");
        require(ok, "payout failed");
    }
}
