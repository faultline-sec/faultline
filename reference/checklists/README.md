# Audit checklists

Questions to ask during a review of five kinds of protocol: [lending](lending.json), [AMMs](amm.json), [vaults](vault.json), [bridges](bridge.json) and [governance](governance.json). Each question says why it matters and what to look for, and links to the bug classes it covers, the PoC recipe that proves it, and a Solodit search for real findings.

Browse and tick them on the site: https://faultline-sec.github.io/faultline/#checklists

**Version 0.x, community review open.** Every question was written by the project and has no named reviewer yet. Reviews are welcome: open a pull request that corrects or adds items, or an issue. Reviewers are credited by name in each item's `provenance.reviewers` (see [CONTRIBUTING.md](../../CONTRIBUTING.md)).

## Item format

```json
{
  "id": "FL-CK-0032",
  "question": "Can a message be executed more than once, or on the wrong chain?",
  "why_it_matters": "...",
  "what_to_look_for": ["...", "..."],
  "class_ids": ["FL-CL-0019"],
  "cookbook_ids": ["FL-R-004"],
  "solodit_query": "bridge replay",
  "solodit": "https://solodit.cyfrin.io/?s=bridge%20replay",
  "provenance": { "author": "Faultline contributors", "reviewers": [], "added": "2026-12-14", "since": "0.9.0" }
}
```

Ids are never reused: `ids.lock` lists them in order and only grows. Rules and checks: [docs/STANDARDS.md](../../docs/STANDARDS.md), section 11, and `scripts/check_checklists.py`.
