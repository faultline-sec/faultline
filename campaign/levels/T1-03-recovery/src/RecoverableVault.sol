// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Campaign T1-03: a vault with a secret recovery code, so the owner can regain control after losing their key.
contract RecoverableVault {
    address public owner;
    bytes32 private recoveryCode;

    constructor(bytes32 _recoveryCode) payable {
        owner = msg.sender;
        recoveryCode = _recoveryCode;
    }

    function recover(bytes32 code) external {
        require(code == recoveryCode, "wrong code");
        owner = msg.sender;
    }

    function withdraw() external {
        require(msg.sender == owner, "not the owner");
        (bool ok, ) = payable(owner).call{value: address(this).balance}("");
        require(ok, "withdraw failed");
    }
}
