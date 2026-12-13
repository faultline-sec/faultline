// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// The signer issues signed vouchers off-chain; each can be redeemed once by the named account.
contract BzVoucher {
    address public immutable signer;
    mapping(bytes32 => bool) public used;

    constructor(address _signer) payable {
        signer = _signer;
    }

    function redeem(uint256 amount, uint256 nonce, uint8 v, bytes32 r, bytes32 s) external {
        bytes32 digest = keccak256(abi.encode(block.chainid, address(this), msg.sender, amount, nonce));
        require(!used[digest], "voucher already used");
        used[digest] = true;
        address recovered = ecrecover(digest, v, r, s);
        require(recovered != address(0) && recovered == signer, "bad signature");
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "payout failed");
    }
}
