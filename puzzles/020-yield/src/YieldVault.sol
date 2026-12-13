// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #020: a yield vault. Depositors get shares; strategy profits are sent to the vault and raise the share price.
contract YieldVault {
    uint256 public totalShares;
    mapping(address => uint256) public sharesOf;

    function deposit() external payable {
        uint256 assetsBefore = address(this).balance - msg.value;
        uint256 minted = totalShares == 0 ? msg.value : msg.value * totalShares / assetsBefore;
        sharesOf[msg.sender] += minted;
        totalShares += minted;
    }

    function withdraw(uint256 shares) external {
        uint256 assets = shares * address(this).balance / totalShares;
        sharesOf[msg.sender] -= shares;
        totalShares -= shares;
        payable(msg.sender).transfer(assets);
    }

    receive() external payable {}
}
