// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Split a payment evenly between up to 20 recipients.
contract BzSplit {
    mapping(address => uint256) public owed;

    function split(address[] calldata to) external payable {
        require(to.length > 0 && to.length <= 20, "1 to 20 recipients");
        uint256 share = msg.value / to.length;
        for (uint256 i = 0; i < to.length; i++) {
            owed[to[i]] += share;
        }
        owed[msg.sender] += msg.value % to.length;
    }

    function withdraw() external {
        uint256 amount = owed[msg.sender];
        owed[msg.sender] = 0;
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "withdraw failed");
    }
}
