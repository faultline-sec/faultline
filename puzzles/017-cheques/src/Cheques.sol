// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #017: signed one-time payouts. Each signature can be used only once.
contract Cheques {
    address public immutable signer;
    mapping(bytes32 => bool) public spent;

    constructor(address _signer) payable {
        signer = _signer;
    }

    function cash(address payable to, uint256 amount, uint256 nonce, uint8 v, bytes32 r, bytes32 s) external {
        bytes32 digest = keccak256(abi.encodePacked(address(this), block.chainid, to, amount, nonce));
        address recovered = ecrecover(digest, v, r, s);
        require(recovered != address(0) && recovered == signer, "bad signature");
        bytes32 chequeId = keccak256(abi.encodePacked(v, r, s));
        require(!spent[chequeId], "already cashed");
        spent[chequeId] = true;
        to.transfer(amount);
    }

    receive() external payable {}
}
