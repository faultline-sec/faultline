// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Cookbook target for the access-control probe. Teaching example only, deliberately broken. Never deploy.
///
/// Fees collect here and are paid to the fee recipient. Only the owner should be able to
/// change who that is.
contract FeeVault {
    address public owner;
    address public feeRecipient;
    bool public paused;

    constructor() payable {
        owner = msg.sender;
        feeRecipient = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "not owner");
        _;
    }

    receive() external payable {}

    function setPaused(bool paused_) external onlyOwner {
        paused = paused_;
    }

    function transferOwnership(address newOwner) external onlyOwner {
        owner = newOwner;
    }

    function setFeeRecipient(address recipient) external {
        feeRecipient = recipient;
    }

    /// Anyone may trigger the payout; the money always goes to feeRecipient.
    function collectFees() external {
        require(!paused, "paused");
        (bool ok,) = feeRecipient.call{value: address(this).balance}("");
        require(ok, "send failed");
    }
}
