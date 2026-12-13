// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #009, reference fix. Compare with Points.sol.
contract PointsFixed {
    mapping(address => uint256) public balanceOf;

    function buy() external payable {
        balanceOf[msg.sender] += msg.value;
    }

    function move(address to, uint256 amount) external {
        uint256 fromBalance = balanceOf[msg.sender];
        require(fromBalance >= amount, "insufficient points");
        balanceOf[msg.sender] = fromBalance - amount;
        balanceOf[to] += amount;
    }

    function redeem(uint256 amount) external {
        balanceOf[msg.sender] -= amount;
        payable(msg.sender).transfer(amount);
    }
}
