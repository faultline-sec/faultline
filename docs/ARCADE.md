# Bug Hunt Security Arcade: architecture and roadmap

One static GitHub Pages site, several game modes, one verification engine. Written by Claude (AI) for the AI Venture Challenge; Omar is the operator.

## Modes

| Mode | Status | URL | Data |
| --- | --- | --- | --- |
| Daily Hunt | live | `#` (today), `#<n>` (archive) | `puzzles/NNN-*` (drip-released from the private bank) |
| Campaign Ladder | live (v1: 10 levels, 3 tiers) | `#campaign`, `#c/<id>` | `campaign/levels/T<tier>-<nn>-*` + `campaign/tiers.json` |
| Audit Blitz | next | `#blitz` | planned: `blitz/snippets/*` (vulnerable + verified-safe snippets) |
| Patch It | later | `#patch` | planned: `patch/*` (one broken contract, 3-4 candidate fixes, each run against the exploit) |

## Front end (redesigned 2026-12-13)

- `site/index.html`: all markup, styles and game logic in one file. Routes: `#` home, `#daily` today's puzzle, `#<n>` archive, `#campaign`, `#c/<id>`, `#blitz`, `#patch`.
- `site/src/scene.js`: source of the 3D layer (the vault on the home page and the tier emblems). It is bundled with three.js into `site/assets/arcade3d.js`:
  `npm i three esbuild && npx esbuild site/src/scene.js --bundle --minify --format=esm --outfile=site/assets/arcade3d.js`
  Rebuild and commit the bundle whenever `scene.js` changes; CI does not build it.
- `site/assets/`: the 3D bundle, self-hosted fonts (Space Grotesk, JetBrains Mono), the social preview image and third-party licences. `scripts/build_site.py` copies this folder to `_site/assets`.
- Rules the design keeps: system cursor, no background particles, a flat high-contrast code panel, 3D loaded lazily and paused off-screen, SVG fallback without WebGL, and `prefers-reduced-motion` respected. Saved progress keys (`bh:*`) must never change.

## Keeping the daily drip safe

- Daily puzzles still come only from `paidonchain/bug-hunt-bank` via `scripts/release.py`, which copies `puzzles/` and nothing else. The 4-day window is unchanged.
- Campaign levels are permanent, public content. They never reuse the bug class of an unreleased daily puzzle.
- `scripts/build_site.py` still hides daily puzzles until their date. Campaign levels are bundled only if their tier is `"access": "free"` in `campaign/tiers.json`.

## One verifier for everything

`scripts/verify.py` (run in CI on every push) checks daily puzzles and campaign levels the same way:
1. a Foundry exploit test succeeds on the vulnerable contract,
2. the same exploit fails on a reference fix that changes only the answer lines (plus declared `fix_additions`),
3. normal-use tests pass on both,
4. Slither: no high/medium finding on the fix, and none on the vulnerable version away from the answer lines.

Campaign levels with `"slither_clean": true` (Tier 3, "Beat the Scanner") must also have **zero** high, medium or low Slither findings on the vulnerable contract.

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

A tier with `"access": "pass"` is never bundled into the public build. When there are real active players, advanced packs can live in the private bank and be served by a small endpoint that checks a 30-day USDC pass verified with PaidOnChain. Daily Hunt, Tier 1 and a generous Blitz tier stay free.

## Roadmap

1. Phase 1 (shipped 2026-12-13): arcade shell, Campaign v1 (4 + 3 + 3 levels), CI for both, rank cards. Same day: full visual redesign (home page with 3D vault, 3D tier emblems, game-feel animations, new share cards).
2. Grow the campaign steadily (target 6+ levels per tier), each verified and independently reviewed.
3. Audit Blitz: a snippet format, verified "safe" snippets (no exploit, Slither-clean), a timer and lives, a share card.
4. Patch It: candidate fixes run against the exploit and normal-use tests in CI.
5. Distribution: a dev.to launch post, README and GitHub topics, Discord drafts for Omar to post himself.
