# Changelog

Faultline follows [semantic versioning](https://semver.org/). Dates are UTC. Corrections to published challenges are listed as errata.

## 0.12.0 (2026-12-17)

Launch readiness: no new modes, quality and safety only.

- **Browser test suite** (Playwright, 51 tests) run in CI on every push: every route in dark and light at 1440, 1280, 1261 and 390 px with no console errors and no horizontal overflow, a single-row desktop header, daily and Triage spoiler gates around 00:00 UTC, streaks and rest days, the mastery grid, Triage timers and untimed scoring, progress import/export (valid files, older files, malformed entries, merge and replace), the security policy and an accessibility audit.
- **Lint**: ESLint on the page's JavaScript (extracted from `site/index.html` with line numbers kept), the 3D scene source, tests and scripts.
- **Security**: a strict Content-Security-Policy generated at build time (inline scripts allowed by SHA-256 hash only, nothing from other origins), an explicit referrer policy, `SECURITY.md`.
- **Accessibility**: code comments, line numbers, locked badges and the light-mode error colour now meet WCAG AA contrast; scrollable code blocks and patch diffs are keyboard-focusable.
- **Launch files**: `robots.txt`, `sitemap.xml`, a web app manifest with icons, an Apple touch icon, and a `404.html` that sends stray paths (for example `/faultline/triage`) to the right page.
- **Monitoring**: a scheduled job checks the live site every 6 hours (pages and assets, today's puzzle in the published build, no page errors, both DOIs resolve).

## 0.11.0 (2026-12-14)

- Triage pacing: 30 s to name the class, 45 s to spot the line or predict the outcome, 60 s to pick the fix, plus 1 s for every line past 15 (up to +20 s). A live seconds counter next to the timer bar turns amber at 10 s and red at 5 s; with reduced motion the bar steps once a second.
- Triage **Untimed** runs (no clock, no speed bonus, a separate best) and a **Projector mode** (larger type, wider page; desktop only).
- Triage "predict the outcome" questions reviewed independently: clearer distractors on six of the nine, a clearer stem on one.
- **Bug-class mastery** on the profile: every released class, weakest first, from your Daily Hunt, Ladder and Hotfix results (Seen, Practised, Fluent, Mastered), with links to practise and to the Field Guide.
- A **Next** line on every result screen with one suggestion: today's daily, the next streak milestone, the next Ladder level, your weakest class or Triage.
- **Streak milestones** and **rest days**: every 7 days in a row earns a rest day (hold up to 2) that covers a missed day. Saved as `bh:rest` and included in progress export and import.
- Display names: **The Ladder** for the campaign and **Hotfix** for Patch It. Links (`#campaign`, `#patch`) and saved progress are unchanged.

## 0.10.0 (2026-12-14)

- New mode, **Triage** (`#triage`, shortcut `Q`): ten rapid-fire rounds of four kinds. Spot the buggy line, name the bug class, pick the patch that really fixes it, or predict what the exploit leaves behind. Combo multiplier up to ×2, three lives or sudden death, harder questions as the run goes on, a score card and a copyable result.
- Triage only uses content that is already public: daily puzzles from days that have passed, campaign levels you have cleared, Patch It challenges you have solved, Audit Blitz snippets, and bug classes from the Field Guide.
- `triage/predict.json`: nine "predict the outcome" questions. Each answer is the value the source's Foundry test asserts, quoted verbatim. `scripts/check_triage.py`, run by `verify.py` in CI, checks the schema, the append-only ids, the sources and the quoted assertions.
- Triage results are saved in this browser as `bh:tri` and are included in progress export and import (merge keeps the better result).

## 0.9.0 (2026-12-14)

- Audit checklists, version 0.x (community review open): 50 questions for lending, AMMs, vaults, bridges and governance in `reference/checklists/`. Each says why it matters and what to look for, and links to bug classes, PoC recipes and a Solodit search. Items that name the bug class of a daily puzzle not yet released appear on the site from that puzzle's day.
- New Audit checklists page (menu, footer, shortcut `L`): filter by protocol, search by keyword, class id, recipe id or item id, tick questions, per-checklist progress and reset. Ticks are saved in this browser as `bh:ck:<checklist>` and are included in progress export and import (merge keeps the union).
- Field Guide entries and Cookbook recipes link to the checklist questions that use them.
- `REVIEWING.md`: three 30-minute review tasks and how reviewers are credited; issue templates for reviews and corrections.
- `scripts/check_checklists.py`, run by `verify.py` in CI: schema, append-only ids, valid class and recipe references, Solodit link format, release gating, and no old names.

## 0.8.0 (2026-12-14)

- Foundry PoC Cookbook: seven reusable harnesses in `reference/cookbook/` (FL-R-001 to FL-R-007): re-entrancy, flash loan, price manipulation, signature replay, access-control probe, invariant fuzzing and a fork-test template. Each has a deliberately broken target, a test written to the scenario / win condition / attempt convention, notes on when to use it and what to change, and links to its bug classes.
- New PoC Cookbook page on the site (menu, footer, shortcut `R`), with search, copyable code and run commands. Field Guide entries link to the recipes for their class.
- `scripts/check_cookbook.py`, run by `verify.py` in CI: validates every recipe, runs the six offline recipes, checks that the invariant recipe's broken contract does fail, and that the fork template compiles.

## 0.7.2 (2026-12-14)

- Faultline 0.7.1 is archived on Zenodo. Benchmark v0.1.0: doi:10.5281/zenodo.25171768. All versions: doi:10.5281/zenodo.25171767. The DOIs are in `CITATION.cff`, the README, `benchmark/README.md` and the Benchmark page, which now gives a BibTeX entry with the DOI.

## 0.7.1 (2026-12-14)

- New home: the repository is now `faultline-sec/faultline` and the site is https://faultline-sec.github.io/faultline/. All links, the citation file and the address on share cards are updated. Saved progress is stored per site address, so progress from the previous address has to be carried over with Export and Import on the profile page.
- No change to challenges, the benchmark data or its results.

## 0.7.0 (2026-12-14)

- Beat the Scanner benchmark v0.1.0: open-source analysis tools run on every released vulnerable/fixed pair, scored against exploit-proven ground truth. Case list, pinned tools, runner, scorer, raw outputs and results are in `benchmark/`; method and limits in `benchmark/README.md`.
- New Benchmark page on the site, linked from the header, menu and footer (shortcut `K`).
- `CITATION.cff` at the repository root.
- CI now also checks the benchmark: the case list must match the repository and contain no unreleased puzzle, Slither's output is re-run and compared, and the published scores must follow from the raw outputs.

## 0.6.0 (2026-12-14)

- Standards: stable ids, bug-class taxonomy with SWC and OWASP Smart Contract Top 10 (2026) mappings, one severity scale, provenance fields, finding schema and grading rubric, and a test convention that separates the win condition from the exploit. See `docs/STANDARDS.md`. Checked in CI by `scripts/check_standards.py`.
- Field Guide entries show their class id, mappings and default severity.
- Profile: export your progress to a file and import it on another browser or device, with merge or replace.
- `CONTRIBUTING.md` with sign-off and credit rules.

## 0.5.0 (2026-12-13)

- The project is now called Faultline. New mark, header, footer and typography. Addresses and saved progress are unchanged.

## 0.4.0 (2026-12-13)

- Audit Blitz (16 snippets) and Patch It (4 challenges). Field Guide, profile and badges, about page, light theme.

## 0.3.0 (2026-12-13)

- New home page and visual design.

## 0.2.0 (2026-12-13)

- Campaign: 10 levels in three tiers, including levels where Slither reports nothing.

## 0.1.0 (2026-11-26)

- Daily puzzle with a verified exploit test for every bug.
