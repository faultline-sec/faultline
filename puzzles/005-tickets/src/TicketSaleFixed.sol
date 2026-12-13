// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #005, reference fix. Compare with TicketSale.sol.
contract TicketSaleFixed {
    uint256 public constant PRICE = 1 ether;
    address public immutable organizer;
    mapping(address => uint256) public tickets;

    constructor() {
        organizer = msg.sender;
    }

    function buy(address[] calldata recipients) external payable {
        require(msg.value == PRICE * recipients.length, "wrong payment");
        for (uint256 i = 0; i < recipients.length; i++) {
            tickets[recipients[i]] += 1;
        }
    }

    function collect() external {
        require(msg.sender == organizer, "not organizer");
        payable(organizer).transfer(address(this).balance);
    }
}
