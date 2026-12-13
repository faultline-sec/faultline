// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #020, reference fix. Compare with YieldVault.sol.
contract YieldVaultFixed {
    uint256 public totalShares;
    mapping(address => uint256) public sharesOf;

    function deposit() external payable {
        uint256 assetsBefore = address(this).balance - msg.value;
        uint256 minted = msg.value * (totalShares + 1e6) / (assetsBefore + 1);
        sharesOf[msg.sender] += minted;
        totalShares += minted;
    }

    function withdraw(uint256 shares) external {
        uint256 assets = shares * (address(this).balance + 1) / (totalShares + 1e6);
        sharesOf[msg.sender] -= shares;
        totalShares -= shares;
        payable(msg.sender).transfer(assets);
    }

    receive() external payable {}
}
