# Faultline standards

These rules apply to everything added from version 0.6.0 onward. They exist so that challenges, the benchmark, the reference material and later assessments all share one vocabulary and can be checked by a machine. `scripts/check_standards.py` enforces the parts marked **checked**; `scripts/verify.py` runs it, so CI fails if any of them is broken.

## 1. Identifiers

Every item has a stable id. An id is never reused or renumbered; a removed item keeps its id and is marked `retired`.

| Kind | Id | Source |
| --- | --- | --- |
| Bug class | `FL-CL-0001` | `taxonomy/classes.json` (**checked** against `taxonomy/ids.lock`) |
| Daily puzzle | `FL-D-023` | derived from the puzzle number |
| Campaign level | `FL-L-T2-01` | derived from the level id |
| Blitz snippet | `FL-B-V03`, `FL-B-S02` | derived from the snippet id |
| Patch challenge | `FL-P-P01` | derived from the challenge id |
| Checklist item | `FL-K-LEND-001` | assigned when added |
| Cookbook recipe | `FL-R-001` | assigned when added |

Existing ids inside challenge files (`18`, `T1-01`, `V03`, `P01`) do not change. The `FL-` form is how other files refer to them.

## 2. Bug classes

`taxonomy/classes.json` lists each class with its id, the `slug` that joins it to `guide/classes.json`, the closest SWC Registry entry, the closest OWASP Smart Contract Top 10 (2026) category and a default severity. **Checked:** unique ids and slugs, every guide entry has exactly one class, every locked id is still present, valid mappings and severity.

A class is added only when a challenge using it is already public. Never add a class for an unreleased daily puzzle.

## 3. Severity

One scale, defined in `taxonomy/severity.json`: rate **impact** and **likelihood** as High, Medium or Low, then read the rating from the matrix.

| Impact \ Likelihood | High | Medium | Low |
| --- | --- | --- | --- |
| **High** | Critical | High | Medium |
| **Medium** | High | Medium | Low |
| **Low** | Medium | Low | Low |

**Info** sits outside the matrix: no effect on funds or behaviour. **Checked:** every `default_severity` rating equals the matrix result.

## 4. Provenance

Every new item (class, checklist item, recipe, benchmark case, and challenges added from 0.6.0) carries:

```json
"provenance": { "author": "Faultline contributors", "reviewers": [], "added": "2026-12-13", "since": "0.6.0" }
```

- `author`: the contributor's name or handle as they choose to be credited, or `Faultline contributors`.
- `reviewers`: people who reviewed the item in a pull request, credited by the name or handle they chose. An empty list means no named reviewer yet. Names are never invented, and nobody is listed without having done the review.
- `added`: date (UTC). `since`: the release that first included it.

## 5. Written findings

`taxonomy/finding.schema.json` defines the fields of a finding: title, severity, class, locations, root cause, impact, proof of concept, recommendation. `taxonomy/rubric.json` defines how one is graded: six criteria, 0 to 2 points each.

## 6. Foundry tests: keep the win condition apart from the exploit

Convention **v1** (all challenges published before 0.6.0) stays valid: `test_exploit*` must pass on the vulnerable contract, `test_fixed*` shows it failing on the fix, `test_normalUse*` passes on both. `scripts/verify.py` enforces it.

Convention **v2** is required for cookbook recipes and for multi-file challenges. See `templates/challenge-v2/`:

1. `setUp()` builds the scenario.
2. `_isSolved()` checks final state only. It must not know how the attack works.
3. `_attempt()` is the only part a solver writes. The reference solution lives in a contract that overrides it.
4. `test_solved()` asserts the scenario starts unsolved, runs `_attempt()` as the player, then asserts `_isSolved()`.

This lets anyone's attempt be run against the same scenario and the same check. **Checked:** the template compiles and its reference solution passes.

## 7. Versions and changes

The project version is in `VERSION` and follows semantic versioning; `CHANGELOG.md` records every release. Published challenges are not edited silently: a correction is listed in the changelog as an erratum. Standards files carry their own `version` field and change only with a changelog entry.

## 8. Saved progress

Progress lives in the browser under `bh:` keys, which never change meaning. The export file format is `{"format": "faultline-progress", "version": 1, "exported_at": "...", "data": {...}}`. New key families may be added; a new format version is needed only if the meaning of an existing key changes. Checklist ticks are stored as `bh:ck:<checklist>` (a sorted list of item ids) and are part of the export.

## 9. Benchmark

`benchmark/` follows these standards: case ids are the `FL-` ids above, classes come from `taxonomy/classes.json`, and the benchmark has its own version in `benchmark/manifest.json`. A benchmark version is immutable once released; new cases or tools mean a new version in a new `results/v<version>/` folder. **Checked:** the manifest matches the repository and lists no unreleased daily puzzle, and the published results equal a fresh scoring of the raw outputs.

## 10. Cookbook recipes

Each recipe in `reference/cookbook/<NNN>-<slug>/` has a `recipe.json` (id `FL-R-NNN`, what it is for, what to change, the fix it tests for, bug classes, provenance), its target contracts in `src/`, and `test/Recipe.t.sol` written to convention v2 (section 6). Ids are append-only in `reference/cookbook/ids.lock`. A recipe is either `run` (passes in CI, nothing skipped) or `template` (needs an external service such as an RPC endpoint; CI checks that it compiles and skips). A contract listed in `expect_fail` must fail; that is how an invariant recipe proves its fuzzer finds the bug. **Checked** by `scripts/check_cookbook.py`, which `scripts/verify.py` runs.

Recipes only use bug classes that are already public, like everything else on the site.

## 11. Audit checklists

`reference/checklists/<protocol>.json` (lending, amm, vault, bridge, governance). Each item has an id `FL-CK-NNNN` (unique across all checklists, append-only in `reference/checklists/ids.lock`), a question ending in `?`, `why_it_matters`, `what_to_look_for`, `class_ids` (taxonomy ids), `cookbook_ids` (recipe ids), `solodit_query` with a `solodit` link built from it, and provenance. An item that names the bug class of a daily puzzle that is not released yet carries `"after": "FL-D-NNN"`; the site leaves it out until that day. Checklists stay at version 0.x with status "community review open" until named reviewers have reviewed them. **Checked** by `scripts/check_checklists.py`, which `scripts/verify.py` runs; it also rejects any item that uses a word pair from the bug-class name of an unreleased puzzle in this repository without the matching `after`.

