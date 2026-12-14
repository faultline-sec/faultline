// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Cookbook target for the signature-replay recipe. Teaching example only. Never deploy.
///
/// A desk that pays out gifts authorised by an off-chain signer. The signed message
/// names the recipient and the amount, but carries no nonce and is never marked as used.
contract GiftDesk {
    address public immutable signer;

    constructor(address signer_) payable {
        signer = signer_;
    }

    function claim(uint256 amount, uint8 v, bytes32 r, bytes32 s) external {
        bytes32 digest = keccak256(abi.encodePacked(msg.sender, amount));
        address recovered = ecrecover(digest, v, r, s);
        require(recovered != address(0) && recovered == signer, "bad signature");
        (bool ok,) = msg.sender.call{value: amount}("");
        require(ok, "send failed");
    }
}
