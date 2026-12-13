// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {TipJar} from "../src/TipJar.sol";

interface Vm {
    function deal(address who, uint256 amount) external;
    function prank(address who) external;
    function startPrank(address who) external;
    function stopPrank() external;
}

/// The v2 convention keeps three things apart:
///   1. the scenario      (setUp)       what is deployed and funded
///   2. the win condition (_isSolved)   a check on final state that knows nothing about the attack
///   3. the attempt       (_attempt)    the only part a solver writes
/// A grader can then run anyone's _attempt against the same scenario and win condition.
abstract contract TipJarChallenge {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address internal constant PLAYER = address(0xA11CE);
    TipJar internal jar;

    function setUp() public {
        jar = new TipJar();
        vm.deal(address(this), 5 ether);
        jar.tip{value: 5 ether}();
    }

    function _isSolved() internal view returns (bool) {
        return address(jar).balance == 0 && PLAYER.balance >= 5 ether;
    }

    function _attempt() internal virtual;

    function test_solved() public {
        require(!_isSolved(), "scenario must start unsolved");
        vm.startPrank(PLAYER);
        _attempt();
        vm.stopPrank();
        require(_isSolved(), "win condition not met");
    }
}

/// The reference solution. A solver's file would look the same with their own _attempt.
contract ReferenceSolution is TipJarChallenge {
    function _attempt() internal override {
        jar.setOwner(PLAYER);
        jar.collect();
    }
}
