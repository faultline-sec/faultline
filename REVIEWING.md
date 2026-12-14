# Reviewing Faultline

Faultline's benchmark and checklists are open for review by people who audit smart contracts for a living. A review takes about 30 minutes, needs no setup beyond a browser (or Foundry, for task 3), and is credited by name if you want it to be.

## Pick one task

**1. Review one checklist (about 30 minutes).** Open one of [lending](reference/checklists/lending.json), [AMM](reference/checklists/amm.json), [vault](reference/checklists/vault.json), [bridge](reference/checklists/bridge.json) or [governance](reference/checklists/governance.json) (or browse them on the [site](https://faultline-sec.github.io/faultline/#checklists)). For each question, tell us whether it is:
- **correct**: the question, why it matters and what to look for are accurate;
- **missing something**: an important case it should mention;
- **wrong or misleading**: say why;
- and which important questions the checklist **does not ask at all**.

**2. Review the benchmark method (about 30 minutes).** Read [benchmark/README.md](benchmark/README.md), especially the scoring rule and the limitations. Tell us where the rule is unfair to a tool, where the corpus selection biases the result, and what a reader could misunderstand from the numbers. Per-case results are in [RESULTS.md](benchmark/results/v0.1.0/RESULTS.md).

**3. Check a few benchmark cases (about 30 minutes, needs Foundry).** Pick three cases from [manifest.json](benchmark/manifest.json). For each, confirm the ground-truth lines are the bug, and that the fixed twin really fixes it. `forge test --match-path "<case folder>/test/*"` runs its tests.

## How to send it

Open an issue with the **Review** template, or comment on one of the pinned "Call for review" issues. Short notes are fine. A pull request with corrections is welcome too.

## Credit

- If your review leads to a change, or confirms items as correct, we add the name or handle you choose to `provenance.reviewers` of the items you reviewed, and to the changelog.
- You choose how you are credited, or not at all.
- Nobody is listed as a reviewer unless they did the review. Being credited means you reviewed the items, not that you endorse the whole project.
- Disagreements are recorded, not hidden: if you think an item is wrong and it stays, the issue stays linked.

## What happens next

We reply to every review. Accepted changes go into the next release, and each release is archived on Zenodo with a DOI, so reviewed versions stay citable.
