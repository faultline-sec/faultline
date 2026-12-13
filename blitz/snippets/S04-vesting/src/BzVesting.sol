// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// ETH vests to one beneficiary, linearly over 100 days.
contract BzVesting {
    uint256 public constant DURATION = 100 days;
    address public immutable beneficiary;
    uint256 public immutable start = block.timestamp;
    uint256 public immutable total;
    uint256 public claimed;

    constructor(address _beneficiary) payable {
        beneficiary = _beneficiary;
        total = msg.value;
    }

    function claim() external {
        uint256 elapsed = block.timestamp - start;
        uint256 vested = elapsed >= DURATION ? total : total * elapsed / DURATION;
        uint256 amount = vested - claimed;
        claimed = vested;
        (bool ok, ) = payable(beneficiary).call{value: amount}("");
        require(ok, "claim failed");
    }
}
