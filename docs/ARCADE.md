# Faultline: architecture and roadmap

One static GitHub Pages site, several training modes, one verification engine. The site is served from `faultline-sec.github.io/faultline`.

## Modes

| Mode | Status | URL | Data |
| --- | --- | --- | --- |
| Daily Hunt | live | `#daily` (today), `#<n>` (archive) | `puzzles/NNN-*` (drip-released from the private bank) |
| The Ladder (campaign) | live (v1: 10 levels, 3 tiers) | `#campaign`, `#c/<id>` | `campaign/levels/T<tier>-<nn>-*` + `campaign/tiers.json` |
| Audit Blitz | live (v1: 16 snippets, 8 vulnerable + 8 safe) | `#blitz` | `blitz/snippets/V<nn>-*` (vulnerable) and `S<nn>-*` (verified safe) |
| Triage | live (v1: 4 question types, 9 predict questions) | `#triage` | drawn from released content + `triage/predict.json` |
| Hotfix (Patch It) | live (v1: 4 challenges, 4 candidate patches each) | `#patch`, `#p/<id>` | `patch/challenges/P<nn>-*` |
| Field Guide | live | `#guide`, `#guide/<class>` | `guide/classes.json` |
| Profile and badges | live | `#profile` | computed from saved progress |
| About, methodology, FAQ | live | `#about`, `#about/faq` | in `site/index.html` |

## Front end

- `site/index.html`: all markup, styles and game logic in one file. Routes: `#` home, `#daily` today's puzzle, `#<n>` archive, `#campaign`, `#c/<id>`, `#blitz`, `#triage`, `#patch`, `#p/<id>`, `#guide`, `#profile`, `#about`. The header is one row on desktop (with a sliding indicator for the current route) and a slide-in menu below 1140px.
- `site/src/scene.js`: source of the 3D layer (the vault on the home page and the tier emblems). It is bundled with three.js into `site/assets/arcade3d.js`:
  `npm i three esbuild && npx esbuild site/src/scene.js --bundle --minify --format=esm --outfile=site/assets/arcade3d.js`
  Rebuild and commit the bundle whenever `scene.js` changes; CI does not build it.
- `site/assets/`: the 3D bundle, self-hosted fonts (Bricolage Grotesque for display, Geist for interface text, JetBrains Mono for code), the social preview image and third-party licences. `scripts/build_site.py` copies this folder to `_site/assets`.
- Rules the design keeps: code is always set with ligatures off (so `==` and `!=` stay two characters), system cursor, no background particles, a flat high-contrast code panel, 3D loaded lazily and paused off-screen, SVG fallback without WebGL, and `prefers-reduced-motion` respected. Saved progress keys (`bh:*`) must never change.

## Keeping the daily drip safe

- Daily puzzles still come only from the private `faultline-sec/faultline-bank` repository via `scripts/release.py`, which copies `puzzles/` and nothing else. The 4-day window is unchanged.
- Campaign levels are permanent, public content. They never reuse the bug class of an unreleased daily puzzle.
- `scripts/build_site.py` still hides daily puzzles until their date. Campaign levels are bundled only if their tier is `"access": "free"` in `campaign/tiers.json`.

## One verifier for everything

`scripts/verify.py` (run in CI on every push) checks daily puzzles and campaign levels the same way:
1. a Foundry exploit test succeeds on the vulnerable contract,
2. the same exploit fails on a reference fix that changes only the answer lines (plus declared `fix_additions`),
3. normal-use tests pass on both,
4. Slither: no high/medium finding on the fix, and none on the vulnerable version away from the answer lines.

Campaign levels with `"slither_clean": true` (Tier 3, "Beat the Scanner") must also have **zero** high, medium or low Slither findings on the vulnerable contract.

## Audit Blitz and Patch It formats

```
blitz/snippets/V03-feeconfig/   puzzle.json, src/X.sol, src/XFixed.sol, test/Snippet.t.sol   (same rules as a level)
blitz/snippets/S02-handover/    snippet.json {safe, title, looks_like, why_safe}, src/X.sol, test/Snippet.t.sol
                                tests: test_attackFails* (the suspected attack must fail) + test_normalUse*; no high/medium Slither finding
patch/challenges/P01-bank/      patch.json {brief, explanation, candidates[{key, file, verdict, label, why}]}
                                src/X.sol (broken) + src/XPatchA..D.sol, test/Patch.t.sol
                                verdicts: correct | exploit | breaks | newbug; exactly one correct
```

## Triage

Ten rounds of four kinds: spot the line, name the class, pick the fix, predict the outcome. Questions are built in the page from content that is already public, with these spoiler rules:

- daily puzzles only from days that have passed (never today's, never tomorrow's, which the build already carries);
- campaign levels only once the player has cleared or revealed them, Patch It challenges only once solved;
- class options only from the Field Guide (released classes only);
- "predict the outcome" questions live in `triage/predict.json` (ids `FL-TQ-NNNN`, `triage/ids.lock` append-only). Each answer is the value the source's Foundry test asserts, quoted verbatim in `proof.assert`; `scripts/check_triage.py` (run by `verify.py`) checks it. A question about a daily puzzle is built into the site only after that puzzle's day.

Timers: 30 s to name the class, 45 s to spot the line or predict the outcome, 60 s to pick the fix, plus 1 s per line past 15 (at most +20 s). Untimed runs have no clock and no speed bonus and keep their own best (`untimedBest`, `untimedRuns` in `bh:tri`).

## Progression (all derived in the browser)

- **Mastery per bug class** (profile): from Daily Hunt wins, Ladder clears and Hotfix solves. Seen = one solved, Practised = half, Fluent = all, Mastered = all on the first try (3 ★ on The Ladder). Today's daily counts only once you have finished it, so the grid never reveals its class.
- **Next line** on result screens, one suggestion in this order: today's open daily; on the Daily result, the next streak milestone; the next Ladder level; the weakest class with a link to practise; Triage.
- **Streak milestones** 3, 7, 14, 30, 60, 100, 365. **Rest days**: every 7 days in a row earns one (hold at most 2). Missed days are covered automatically when you next win today's daily, if you hold enough rest days; a lost daily still resets the streak. Stored as `bh:rest` {held, earned, used[dates]}, included in export/import (merge: larger held/earned, union of used dates).

```
triage/predict.json   {items[{id, source: "blitz:Vnn" | "daily:N", difficulty, stem, options[4], answer, why, proof{test, assert}, provenance}]}
                                tests: test_exploitWorksOnVulnerable, test_normalUseVulnerable, and per candidate
                                test_<K>_exploitStopped + test_<K>_normalUse (correct), test_<K>_exploitStillWorks,
                                test_<K>_breaksHonestUse or test_<K>_newBug
```

Contract names shown to players must not give the answer away (no "Safe", "Fixed", "Vuln" in a Blitz snippet's name).

## Field Guide and spoilers

`guide/classes.json` describes bug classes. Add an entry only when a challenge using that class is already public (campaign, blitz, patch, or a daily puzzle whose date has passed). Never add an entry for an unreleased daily puzzle. On the site, links from a class to a specific daily puzzle or level only appear after the player has finished it.

## Themes

Dark is the default; light ("paper and ink") is toggled from the header and stored in `bh:theme`. All colours are CSS variables in `site/index.html`; the 3D layer listens for the `bh-theme` event and relights itself. Test every site change in both themes.

## Level format

```
campaign/levels/T2-01-staking/
  puzzle.json            id, tier, title, difficulty, answer_lines, bug_class, hint, explanation[, slither_clean, fix_additions]
  src/StakingPool.sol        vulnerable
  src/StakingPoolFixed.sol   reference fix
  test/Level.t.sol           exploit + fixed + normal-use tests
```

## Progress, ranks and sharing

Everything is in `localStorage` under the existing `bh:` prefix (daily keys unchanged; campaign uses `bh:c:<id>`). Stars: 3 for a first-click find, minus one per miss, 0 if revealed. Clearing every level of a tier awards its rank (Bug Spotter, Protocol Auditor, Principal Hunter) and unlocks the next tier. Players can copy their rank as text or download a 1200x630 rank card.

## Monetization hook (not active)

A tier with `"access": "pass"` is never bundled into the public build. Nothing is gated today. If advanced packs are ever added, Daily Hunt, Tier 1 and a generous Blitz tier stay free.

## Roadmap

1. Phase 1 (shipped 2026-12-13): multi-mode shell, Campaign v1 (4 + 3 + 3 levels), CI for both, rank cards. Same day: full visual redesign (home page with 3D vault, 3D tier emblems, game-feel animations, new share cards).
2. Grow the campaign steadily (target 6+ levels per tier), each verified and independently reviewed.
3. Shipped 2026-12-14: Audit Blitz v1, Patch It v1, Field Guide, Profile and badges, About/FAQ, light mode, new backdrop.
4. Shipped 2026-12-14 (0.11.0): display names The Ladder (campaign) and Hotfix (Patch It); routes and storage keys unchanged. Bug-class mastery grid on the profile, a "Next" line on every result screen, streak milestones and rest days (`bh:rest`), Triage untimed and projector modes and longer timers.
5. Keep growing: campaign to 6+ levels per tier, Blitz to 30+ snippets, Patch It to 10+ challenges, each verified and independently reviewed.
5. Shipped 2026-12-14: the Faultline name and mark, a new header and footer, new typography.
