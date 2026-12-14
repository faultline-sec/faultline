// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {ILedger, Ledger, LedgerFixed} from "../src/Ledger.sol";

interface Vm {
    function prank(address who) external;
    function startPrank(address who) external;
    function stopPrank() external;
}

// RECIPE FL-R-006: invariant fuzzing setup.
//
// Write down what must always be true, then let the fuzzer call your contract in
// random sequences until it breaks. No forge-std needed: Foundry reads the targets
// from targetContracts() and checks every invariant_* function after each call.
//
// Run:  forge test --match-path "reference/cookbook/006-invariant-fuzz/test/*"
// The contract BrokenLedgerInvariants is EXPECTED TO FAIL: that failure, with its
// call sequence, is the fuzzer finding the bug. CI checks that it fails and that
// FixedLedgerInvariants passes.

Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

/// The reusable part: a handler. The fuzzer calls it; it turns random numbers into
/// realistic calls (known actors, amounts they can afford) so runs are not wasted on reverts.
contract Handler {
    ILedger public immutable ledger;
    address[3] public actors = [address(0xA1), address(0xB2), address(0xC3)]; // CHANGE (1): who interacts

    constructor(ILedger ledger_) {
        ledger = ledger_;
    }

    // CHANGE (2): one function per action users can take, with inputs bounded to sensible values.
    function transfer(uint256 fromSeed, uint256 toSeed, uint256 amount) external {
        address from = actors[fromSeed % 3];
        address to = actors[toSeed % 3];
        uint256 balance = ledger.balanceOf(from);
        if (balance == 0) return;
        amount = amount % (balance + 1);
        vm.prank(from);
        ledger.transfer(to, amount);
    }
}

abstract contract LedgerInvariants {
    ILedger internal ledger;
    Handler internal handler;

    function _deploy() internal virtual returns (ILedger);

    function setUp() public {
        ledger = _deploy();
        handler = new Handler(ledger);
        for (uint256 i; i < 3; i++) ledger.mint(handler.actors(i), 100 ether);
    }

    /// Only the handler is fuzzed.
    function targetContracts() public view returns (address[] memory t) {
        t = new address[](1);
        t[0] = address(handler);
    }

    // CHANGE (3): the property that must hold after any sequence of calls.
    function invariant_balancesAddUpToSupply() public view {
        uint256 sum;
        for (uint256 i; i < 3; i++) sum += ledger.balanceOf(handler.actors(i));
        require(sum == ledger.totalSupply(), "balances no longer add up to the supply");
    }
}

/// Passes: the property holds on the fixed ledger.
contract FixedLedgerInvariants is LedgerInvariants {
    function _deploy() internal override returns (ILedger) {
        return new LedgerFixed();
    }
}

/// Expected to fail: the fuzzer finds a sequence that breaks the property.
contract BrokenLedgerInvariants is LedgerInvariants {
    function _deploy() internal override returns (ILedger) {
        return new Ledger();
    }
}

/// The counterexample, written down as an ordinary scenario so it runs the same way every time.
abstract contract LedgerScenario {
    address internal constant PLAYER = address(0xA11CE);
    Ledger internal ledger;

    // 1. Scenario: the player owns 10 points out of 1,010.
    function setUp() public {
        ledger = new Ledger();
        ledger.mint(PLAYER, 10 ether);
        ledger.mint(address(0xB0B), 1000 ether);
    }

    // 2. Win condition: the player holds more points than were ever minted for them.
    function _isSolved() internal view returns (bool) {
        return ledger.balanceOf(PLAYER) > 10 ether && ledger.totalSupply() == 1010 ether;
    }

    // 3. The attempt.
    function _attempt() internal virtual;

    function test_solved() public {
        require(!_isSolved(), "scenario must start unsolved");
        vm.startPrank(PLAYER);
        _attempt();
        vm.stopPrank();
        require(_isSolved(), "win condition not met");
    }
}

contract ReferenceSolution is LedgerScenario {
    function _attempt() internal override {
        ledger.transfer(PLAYER, 10 ether); // a transfer to yourself: the second write uses a stale balance
    }
}
