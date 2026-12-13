// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #007, reference fix. Compare with Voucher.sol.
///
contract VoucherFixed {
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
        require(recovered != address(0) && recovered == signer, "bad signature");
        redeemed[msg.sender] = true;
        payable(msg.sender).transfer(1 ether);
    }

    receive() external payable {}
}
