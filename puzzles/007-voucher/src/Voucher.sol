// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #007: vouchers worth 1 ETH, redeemable with a signature from the signer.
/// The owner funds the contract first and sets the signer later.
contract Voucher {
    address public immutable owner;
    address public signer;
    mapping(address => bool) public redeemed;

    constructor() payable {
        owner = msg.sender;
    }

    function setSigner(address newSigner) external {
        require(msg.sender == owner, "not owner");
        signer = newSigner;
    }

    function redeem(uint8 v, bytes32 r, bytes32 s) external {
        require(!redeemed[msg.sender], "already redeemed");
        bytes32 h = keccak256(abi.encodePacked(address(this), msg.sender));
        address recovered = ecrecover(h, v, r, s);
        require(recovered == signer, "bad signature");
        redeemed[msg.sender] = true;
        payable(msg.sender).transfer(1 ether);
    }

    receive() external payable {}
}
