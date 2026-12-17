# Faultline

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25171767.svg)](https://doi.org/10.5281/zenodo.25171767)

**Smart-contract security training, proven by exploit tests.** Find the line with the bug, in your browser, with nothing to install.

Faultline is an independent, open-source training platform for Solidity auditing. Five modes:

- **Daily Hunt:** one puzzle a day, 3 tries, keep your streak.
- **The Ladder** (the campaign): three ranked tiers, from Fundamentals through Protocol & DeFi Logic to **Beat the Scanner**: contracts where Slither reports zero findings and only the business logic gives the bug away.
- **Audit Blitz:** vulnerable or safe? 20 seconds a snippet, three lives. Half of them only look guilty.
- **Triage:** ten mixed rapid-fire calls: spot the buggy line, name the bug class, pick the safe patch, or predict the outcome a Foundry test asserts. Optional untimed and projector modes.
- **Hotfix** (Patch It): a broken contract and four candidate fixes. Only one stops the exploit without breaking honest users.

Plus a spoiler-free **Field Guide** to every bug class, a profile with badges, and dark and light themes. No account, no wallet, no tracking.

**Play: https://faultline-sec.github.io/faultline/** · [Campaign](https://faultline-sec.github.io/faultline/#campaign) · [Audit Blitz](https://faultline-sec.github.io/faultline/#blitz) · [Triage](https://faultline-sec.github.io/faultline/#triage) · [Patch It](https://faultline-sec.github.io/faultline/#patch)

## Every challenge is machine-verified

A daily puzzle, campaign level, Blitz snippet or Patch It challenge is published only if `scripts/verify.py` passes in CI:

1. **The bug is real:** a Foundry exploit test must *succeed* against the vulnerable contract.
2. **The answer is the bug:** the same exploit must *fail* against a fixed version that differs **only on the answer lines**.
3. **Nothing else breaks:** normal-use tests must pass on both versions.
4. **No second bug:** Slither reports no high/medium issue on the fixed version, and every finding on the vulnerable version sits on an answer line.

Campaign "Beat the Scanner" levels must additionally have **zero** high, medium or low Slither findings on the vulnerable contract.

Audit Blitz "safe" snippets must survive attack tests and be Slither-clean. In Patch It, every candidate patch is run against the exploit and the normal-use tests, and exactly one may pass both.

If a fix genuinely needs new code away from the answer (say, a pull-payment function), the puzzle must declare each addition with a reason in `fix_additions`.

Found a puzzle that's wrong or ambiguous? Open an issue; it gets fixed the same day.

Unreleased puzzles are kept in a private repo and land here on their release day, so the answers to future puzzles are never public. (On the site, answers are only lightly obfuscated; peeking just spoils your own fun.) Hints and explanations went through an independent review pass before launch.

## Layout

```
puzzles/NNN-name/
  src/<Contract>.sol        the puzzle (vulnerable)
  src/<Contract>Fixed.sol   the reference fix (answer lines only)
  test/Puzzle.t.sol         exploit + fixed + normal-use tests
  puzzle.json               title, difficulty, answer_lines, hint, explanation
campaign/levels/T<tier>-<nn>-name/   same layout (test/Level.t.sol); permanent levels
campaign/tiers.json                   tier names, ranks, access
```

**PoC Cookbook:** [reusable Foundry harnesses](reference/cookbook/README.md) for proving a finding: re-entrancy, flash loans, price manipulation, signature replay, access control, invariant fuzzing and fork tests. Browse: https://faultline-sec.github.io/faultline/#cookbook

**Review it:** if you audit smart contracts, a 30-minute review of a checklist or the benchmark method is the most useful contribution right now. See [REVIEWING.md](REVIEWING.md).

**Audit checklists:** [questions for lending, AMMs, vaults, bridges and governance](reference/checklists/README.md), each linked to bug classes, PoC recipes and Solodit (version 0.x, community review open). Browse: https://faultline-sec.github.io/faultline/#checklists

**Benchmark:** [Beat the Scanner](benchmark/README.md) runs open-source analysis tools on every released challenge and reports detection and false-alarm rates ([results](benchmark/results/v0.1.0/RESULTS.md), [how to cite](CITATION.cff)). Archived on Zenodo: [doi:10.5281/zenodo.25171768](https://doi.org/10.5281/zenodo.25171768) (this version), [doi:10.5281/zenodo.25171767](https://doi.org/10.5281/zenodo.25171767) (all versions).

Standards (ids, bug-class taxonomy, severity scale, test conventions): [docs/STANDARDS.md](docs/STANDARDS.md). Contributing: [CONTRIBUTING.md](CONTRIBUTING.md). Changes: [CHANGELOG.md](CHANGELOG.md).

Architecture and roadmap: [docs/ARCADE.md](docs/ARCADE.md). Licence: [MIT](LICENSE). The site is static: one HTML file plus `site/assets/` (a lazy-loaded three.js bundle built from `site/src/scene.js`, and self-hosted fonts).

Run locally: `pip install slither-analyzer && python3 scripts/verify.py` (challenges: Foundry exploit tests, Slither, standards).

Site checks: `npm ci && npx playwright install chromium && npm test` runs ESLint on the page's JavaScript and the browser suite (every route in dark and light at four widths, the Content-Security-Policy, the spoiler gates around 00:00 UTC, progress import/export validation and an accessibility audit). CI runs both on every push; a scheduled job checks the live site every 6 hours. Security: [SECURITY.md](SECURITY.md).

Play: **https://faultline-sec.github.io/faultline/** (new puzzle daily at 00:00 UTC; `scripts/build_site.py` only publishes puzzles released so far).
