// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #026: clubs with a shared balance that every member may spend.
contract Clubs {
    struct Club {
        address owner;
        uint256 balance;
        mapping(address => bool) isMember;
    }

    mapping(uint256 => Club) public clubs;

    function open(uint256 id) external {
        require(clubs[id].owner == address(0), "id in use");
        clubs[id].owner = msg.sender;
        clubs[id].isMember[msg.sender] = true;
    }

    function addMember(uint256 id, address who) external {
        require(clubs[id].owner == msg.sender, "not the owner");
        clubs[id].isMember[who] = true;
    }

    function deposit(uint256 id) external payable {
        require(clubs[id].isMember[msg.sender], "members only");
        clubs[id].balance += msg.value;
    }

    function spend(uint256 id, address payable to, uint256 amount) external {
        require(clubs[id].isMember[msg.sender], "members only");
        clubs[id].balance -= amount;
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "payment failed");
    }

    function close(uint256 id) external {
        require(clubs[id].owner == msg.sender, "not the owner");
        require(clubs[id].balance == 0, "spend the balance first");
        delete clubs[id];
    }
}
