// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #006: a faucet paying out signed claims, one per user.
/// The team deployed several of these with the same signer key.
contract Faucet {
    address public immutable signer;
    mapping(address => bool) public claimed;

    constructor(address _signer) payable {
        signer = _signer;
    }

    function claimHash(address user, uint256 amount) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(user, amount));
    }

    function claim(uint256 amount, uint8 v, bytes32 r, bytes32 s) external {
        require(!claimed[msg.sender], "already claimed");
        require(ecrecover(claimHash(msg.sender, amount), v, r, s) == signer, "bad signature");
        claimed[msg.sender] = true;
        payable(msg.sender).transfer(amount);
    }

    receive() external payable {}
}
