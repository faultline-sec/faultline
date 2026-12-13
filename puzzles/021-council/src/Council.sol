// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #021: two of three council members must agree before money leaves.
contract Council {
    struct Proposal {
        address to;
        uint256 amount;
        uint256 approvals;
        bool paid;
    }

    mapping(address => bool) public isMember;
    Proposal[] public proposals;

    constructor(address a, address b, address c) payable {
        isMember[a] = isMember[b] = isMember[c] = true;
    }

    function propose(address to, uint256 amount) external returns (uint256 id) {
        require(isMember[msg.sender], "not a member");
        proposals.push(Proposal(to, amount, 0, false));
        return proposals.length - 1;
    }

    function approve(uint256 id) external {
        require(isMember[msg.sender], "only members approve");
        proposals[id].approvals += 1;
    }

    function execute(uint256 id) external {
        require(isMember[msg.sender], "only members execute");
        Proposal storage p = proposals[id];
        require(p.approvals >= 2 && !p.paid, "not payable");
        p.paid = true;
        (bool ok, ) = p.to.call{value: p.amount}("");
        require(ok, "payment failed");
    }
}
