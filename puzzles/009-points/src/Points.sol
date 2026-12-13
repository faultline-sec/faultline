// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #009: loyalty points that can be redeemed for ETH, 1 point = 1 wei.
contract Points {
    mapping(address => uint256) public balanceOf;

    function buy() external payable {
        balanceOf[msg.sender] += msg.value;
    }

    function move(address to, uint256 amount) external {
        uint256 fromBalance = balanceOf[msg.sender];
        uint256 toBalance = balanceOf[to];
        require(fromBalance >= amount, "insufficient points");
        balanceOf[msg.sender] = fromBalance - amount;
        balanceOf[to] = toBalance + amount;
    }

    function redeem(uint256 amount) external {
        balanceOf[msg.sender] -= amount;
        payable(msg.sender).transfer(amount);
    }
}
