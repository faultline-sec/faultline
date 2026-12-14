# Foundry PoC Cookbook

Reusable proof-of-concept harnesses for smart-contract audits. Each recipe is a small, runnable Foundry project with a deliberately vulnerable target and a test that proves the issue. Copy the reusable part, change the marked lines, and point it at your own target.

Browse them on the site: https://faultline-sec.github.io/faultline/#cookbook

| Id | Recipe | In CI |
| --- | --- | --- |
| FL-R-001 | [Re-entrancy harness](001-reentrancy) | runs |
| FL-R-002 | [Flash-loan harness](002-flash-loan) | runs |
| FL-R-003 | [Price-manipulation harness](003-price-manipulation) | runs |
| FL-R-004 | [Signature-replay harness](004-signature-replay) | runs |
| FL-R-005 | [Access-control probe](005-access-control-probe) | runs |
| FL-R-006 | [Invariant fuzzing setup](006-invariant-fuzz) | runs; one contract is expected to fail (the fuzzer finding the bug) |
| FL-R-007 | [Fork-test template](007-fork-test) | compiles only; needs `FORK_URL` |

## Layout

```
reference/cookbook/<NNN>-<slug>/
  recipe.json        id, when to use, what to change, defence, bug classes, provenance
  src/               the target contracts (teaching examples, never deploy)
  test/Recipe.t.sol  the reusable harness and a scenario that uses it
```

Every test follows the convention in [docs/STANDARDS.md](../../docs/STANDARDS.md): `setUp()` builds the scenario, `_isSolved()` checks only the final state, `_attempt()` is the part you write, and `test_solved()` runs it as the player. There is no forge-std dependency.

## Run

```
forge test --match-path "reference/cookbook/001-reentrancy/test/*"
FORK_URL=<rpc> forge test --match-path "reference/cookbook/007-fork-test/test/*"
```

`scripts/check_cookbook.py` (run by `scripts/verify.py` in CI) validates every `recipe.json`, runs every recipe, checks that the invariant recipe's broken contract does fail, and checks that the fork template compiles.

## Licence

MIT. The targets are broken on purpose. Never deploy them.
