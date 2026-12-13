// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Reference fix for BzClub.sol.
contract BzClubFixed {
    address public admin;
    bool public ready;

    function setup(address _admin) external {
        require(!ready, "already set up");
        admin = _admin;
        ready = true;
    }
}
