// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Faultline #024, reference fix. Compare with PassList.sol.
contract PassListFixed {
    struct Pass {
        address holder;
        uint256 expires;
    }

    address payable public immutable owner = payable(msg.sender);
    Pass[] public passes;

    function buy() external payable {
        require(msg.value == 1 ether, "a pass costs 1 ether");
        passes.push(Pass(msg.sender, block.timestamp + 30 days));
    }

    function purge() external {
        for (uint256 i = 0; i < passes.length; ) {
            if (passes[i].expires < block.timestamp) {
                passes[i] = passes[passes.length - 1];
                passes.pop();
                continue; // check the entry that just moved into slot i
            }
            i++;
        }
    }

    /// Reports who is on the list, expired or not. The door always calls purge() first.
    function isListed(address who) external view returns (bool) {
        for (uint256 i = 0; i < passes.length; i++) {
            if (passes[i].holder == who) return true;
        }
        return false;
    }

    function withdraw() external {
        require(msg.sender == owner, "not the owner");
        (bool ok, ) = owner.call{value: address(this).balance}("");
        require(ok, "withdraw failed");
    }
}
