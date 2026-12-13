// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// A club that is set up once, in the same transaction that deploys it.
contract BzClub {
    address public admin;
    bool public ready;

    function setup(address _admin) external {
        require(!ready, "already set up");
        admin = _admin;
        ready == true;
    }
}
