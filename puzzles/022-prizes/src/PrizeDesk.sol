// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #022: sponsors fund a prize for a player's handle in an event.
contract PrizeDesk {
    mapping(string => mapping(string => bool)) public taken;
    mapping(bytes32 => address) public playerOf;
    mapping(bytes32 => uint256) public prizeOf;

    function entryId(string memory eventName, string memory handle) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(eventName, handle));
    }

    function join(string calldata eventName, string calldata handle) external {
        require(!taken[eventName][handle], "handle taken in this event");
        taken[eventName][handle] = true;
        playerOf[entryId(eventName, handle)] = msg.sender;
    }

    function fund(string calldata eventName, string calldata handle) external payable {
        bytes32 id = entryId(eventName, handle);
        require(playerOf[id] != address(0), "no such player");
        prizeOf[id] += msg.value;
    }

    function claim(string calldata eventName, string calldata handle) external {
        bytes32 id = entryId(eventName, handle);
        require(playerOf[id] == msg.sender, "not your prize");
        uint256 amount = prizeOf[id];
        prizeOf[id] = 0;
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "claim failed");
    }
}
