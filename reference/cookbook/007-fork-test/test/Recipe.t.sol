// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {IWETH9} from "../src/IWETH9.sol";

interface Vm {
    function deal(address who, uint256 amount) external;
    function startPrank(address who) external;
    function stopPrank() external;
    function envOr(string calldata name, string calldata fallbackValue) external view returns (string memory);
    function createSelectFork(string calldata url, uint256 blockNumber) external returns (uint256);
    function label(address who, string calldata name) external;
    function skip(bool skipTest) external;
}

// RECIPE FL-R-007: fork-test TEMPLATE.
//
// Runs a scenario against real deployed contracts by forking a chain at a fixed block.
// It needs an RPC endpoint, so it cannot run offline: without FORK_URL every test
// here is SKIPPED (CI only checks that it compiles).
//
// Run:  FORK_URL=<your mainnet RPC> forge test --match-path "reference/cookbook/007-fork-test/test/*" -vv
//
// The example does nothing harmful: it wraps and unwraps 1 ETH with WETH9, to show
// the moving parts (pinned block, labels, funding, prank, assertions on real state).
// Only run attack scenarios against forks, never against a live network.

abstract contract ForkScenario {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address internal constant PLAYER = address(0xA11CE);

    // CHANGE (1): the contracts you test against, and the block you pin.
    IWETH9 internal constant WETH = IWETH9(0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2);
    uint256 internal constant FORK_BLOCK = 21_000_000; // pin a block so results do not drift

    bool internal forked;
    uint256 internal supplyBefore;

    // 1. Scenario: real chain state at FORK_BLOCK, plus whatever the attempt needs.
    function setUp() public {
        string memory url = vm.envOr("FORK_URL", string(""));
        if (bytes(url).length == 0) return; // no RPC: tests below skip themselves
        vm.createSelectFork(url, FORK_BLOCK);
        forked = true;
        vm.label(address(WETH), "WETH9");
        vm.label(PLAYER, "player");
        vm.deal(PLAYER, 1 ether); // CHANGE (2): fund the player (vm.deal for ETH; for tokens, use a known holder or deal-style helpers)
        supplyBefore = WETH.totalSupply();
    }

    // 2. Win condition: read real state after the attempt.
    function _isSolved() internal view returns (bool) {
        return WETH.balanceOf(PLAYER) == 0 && PLAYER.balance == 1 ether && WETH.totalSupply() == supplyBefore;
    }

    // 3. The attempt.
    function _attempt() internal virtual;

    function test_solved() public {
        if (!forked) {
            vm.skip(true);
            return;
        }
        vm.startPrank(PLAYER);
        _attempt();
        vm.stopPrank();
        require(_isSolved(), "win condition not met");
    }
}

contract ReferenceSolution is ForkScenario {
    function _attempt() internal override {
        // CHANGE (3): your steps against the forked contracts.
        WETH.deposit{value: 1 ether}();
        require(WETH.balanceOf(PLAYER) == 1 ether, "deposit not credited");
        WETH.withdraw(1 ether);
    }
}
