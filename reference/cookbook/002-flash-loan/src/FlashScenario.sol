// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Cookbook targets for the flash-loan recipe. Teaching examples only. Never deploy.

interface IFlashBorrower {
    function onFlashLoan(uint256 amount) external;
}

/// A minimal fee-free ETH flash lender: lend, call back, require the money back.
contract FlashLender {
    receive() external payable {}

    function flashLoan(uint256 amount) external {
        uint256 before = address(this).balance;
        require(amount <= before, "not enough liquidity");
        (bool ok,) = msg.sender.call{value: amount}("");
        require(ok, "send failed");
        IFlashBorrower(msg.sender).onFlashLoan(amount);
        require(address(this).balance >= before, "loan not repaid");
    }
}

/// A savings club that pays a one-off bonus to any member holding a large deposit.
/// It checks the deposit at the moment of the claim, and deposits can leave in the same transaction.
contract BonusClub {
    uint256 public constant THRESHOLD = 100 ether;
    mapping(address => uint256) public deposits;
    uint256 public bonusPot;
    bool public bonusPaid;

    constructor() payable {
        bonusPot = msg.value;
    }

    function deposit() external payable {
        deposits[msg.sender] += msg.value;
    }

    function withdraw() external {
        uint256 amount = deposits[msg.sender];
        deposits[msg.sender] = 0;
        (bool ok,) = msg.sender.call{value: amount}("");
        require(ok, "send failed");
    }

    function claimBonus() external {
        require(!bonusPaid, "bonus already paid");
        require(deposits[msg.sender] >= THRESHOLD, "deposit too small");
        bonusPaid = true;
        uint256 amount = bonusPot;
        bonusPot = 0;
        (bool ok,) = msg.sender.call{value: amount}("");
        require(ok, "send failed");
    }
}
