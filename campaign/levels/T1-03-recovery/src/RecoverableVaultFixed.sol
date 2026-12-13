// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Campaign T1-03, reference fix. Compare with RecoverableVault.sol.
contract RecoverableVaultFixed {
    address public owner;
    bytes32 private recoveryHash; // keccak256(abi.encode(code)), computed off-chain

    constructor(bytes32 _recoveryHash) payable {
        owner = msg.sender;
        recoveryHash = _recoveryHash;
    }

    function recover(bytes32 code) external {
        require(keccak256(abi.encode(code)) == recoveryHash, "wrong code");
        delete recoveryHash; // single use: calling recover() reveals the code
        owner = msg.sender;
    }

    function withdraw() external {
        require(msg.sender == owner, "not the owner");
        (bool ok, ) = payable(owner).call{value: address(this).balance}("");
        require(ok, "withdraw failed");
    }
}
