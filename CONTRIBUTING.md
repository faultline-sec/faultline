# Contributing to Faultline

Corrections, reviews and new material are welcome. Open an issue for anything wrong or unclear, or a pull request for a change.

To review the benchmark or a checklist, start with [REVIEWING.md](REVIEWING.md): three tasks of about 30 minutes each, and how reviewers are credited.

## What a contribution needs

- **A challenge, snippet or patch:** the vulnerable code, a reference fix, and Foundry tests that prove both. `python3 scripts/verify.py` must pass.
- **A bug class, checklist item or recipe:** follow [docs/STANDARDS.md](docs/STANDARDS.md). `python3 scripts/check_standards.py` must pass.
- **A cookbook recipe:** a folder in `reference/cookbook/` with `recipe.json`, the target in `src/` and a test in `test/` written to the convention in `docs/STANDARDS.md`. `python3 scripts/check_cookbook.py` must pass.
- **A checklist review or item:** edit the file in `reference/checklists/`. New items get the next id and are appended to `ids.lock`; never renumber or delete an id. If you reviewed items, add the name or handle you want credited to their `provenance.reviewers`. `python3 scripts/check_checklists.py` must pass.
- **A review:** comment on the pull request or open one with corrections. Say how you want to be credited.

Never include the answer to a daily puzzle that has not been released yet, and do not add its bug class anywhere public.

## Credit

Authors and reviewers are credited in the item's `provenance` field, by the name or handle they choose. You can also contribute without being named. Nobody is listed as a reviewer unless they did the review.

## Sign-off

Add a `Signed-off-by: Your Name <email>` line to each commit (`git commit -s`). By signing off you confirm the [Developer Certificate of Origin 1.1](https://developercertificate.org/): the work is yours to submit under this project's licence.

## Licence of contributions

Contributions are licensed under the MIT licence in [LICENSE](LICENSE). That licence lets anyone, including this project, reuse the material in training, benchmarks and assessments.
