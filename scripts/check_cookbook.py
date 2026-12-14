#!/usr/bin/env python3
"""Check the Foundry PoC Cookbook (reference/cookbook/): metadata, conventions, and that every recipe runs.

  * recipe.json: required fields, id matches the folder, ids never reused (ids.lock), bug classes exist.
  * Every test file follows the v2 convention (setUp / _isSolved / _attempt / test_solved).
  * ci = "run": forge test passes with nothing skipped. Contracts listed in expect_fail are run on their
    own and MUST fail (an invariant the fuzzer is meant to break).
  * ci = "template": compiles, and every test skips itself without an RPC endpoint.
"""
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
BOOK = ROOT / "reference" / "cookbook"
errors = []
need = lambda ok, msg: ok or errors.append(msg)
ENV = dict(os.environ, FOUNDRY_INVARIANT_RUNS="32", FOUNDRY_INVARIANT_DEPTH="20", FOUNDRY_FUZZ_SEED="0x1")


def forge(args):
    cmd = ["forge", "test"] + args
    if os.environ.get("SOLC"):
        cmd += ["--use", os.environ["SOLC"]]
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, env=ENV)
    return r.returncode, r.stdout + r.stderr


def counts(out):
    m = re.findall(r"(\d+) tests passed, (\d+) failed, (\d+) skipped", out)
    return tuple(int(x) for x in m[-1]) if m else (0, 0, 0)


tax = {c["id"]: c for c in json.loads((ROOT / "taxonomy" / "classes.json").read_text())["classes"]}
locked = (BOOK / "ids.lock").read_text().split()
need(len(set(locked)) == len(locked), "cookbook ids.lock: duplicate id")
dirs = sorted(d for d in BOOK.iterdir() if d.is_dir())
seen = []
for d in dirs:
    w = f"cookbook {d.name}"
    m = re.fullmatch(r"(\d{3})-([a-z0-9-]+)", d.name)
    need(m, f"{w}: folder must be NNN-slug")
    r = json.loads((d / "recipe.json").read_text())
    seen.append(r.get("id"))
    need(m and r.get("id") == f"FL-R-{m.group(1)}" and r.get("slug") == m.group(2), f"{w}: id/slug must match the folder")
    for k, t in (("title", str), ("summary", str), ("reusable", str), ("defence", str), ("when_to_use", list), ("what_to_change", list), ("classes", list), ("owasp_sc_top10", list), ("expect_fail", list)):
        need(isinstance(r.get(k), t) and r.get(k), f"{w}: {k} missing") if k not in ("classes", "owasp_sc_top10", "expect_fail") else need(isinstance(r.get(k), t), f"{w}: {k}")
    need(r.get("ci") in ("run", "template"), f"{w}: ci must be run or template")
    for c in r.get("classes", []):
        need(c in tax and tax[c]["status"] == "active", f"{w}: unknown or retired class {c}")
    for o in r.get("owasp_sc_top10", []):
        need(re.fullmatch(r"SC(0[1-9]|10):2026", o), f"{w}: owasp {o}")
    p = r.get("provenance", {})
    need(isinstance(p.get("author"), str) and p["author"].strip() and isinstance(p.get("reviewers"), list)
         and re.fullmatch(r"\d{4}-\d{2}-\d{2}", str(p.get("added", ""))) and re.fullmatch(r"\d+\.\d+\.\d+", str(p.get("since", ""))), f"{w}: provenance")
    files = [d / f for f in r.get("files", {}).get("src", [])] + [d / r.get("files", {}).get("test", "")]
    need(all(f.is_file() for f in files) and r["files"]["src"], f"{w}: listed files missing")
    test = (d / r["files"]["test"]).read_text()
    for token in ("function setUp()", "function _isSolved()", "function _attempt()", "function test_solved()", "contract ReferenceSolution"):
        need(token in test, f"{w}: test does not follow the convention (missing {token})")
    for c in r.get("expect_fail", []):
        need(re.search(rf"\bcontract {c}\b", test), f"{w}: expect_fail contract {c} not found")
    if not shutil.which("forge"):
        continue
    path = ["--match-path", f"{d.relative_to(ROOT)}/test/*"]
    if r["ci"] == "run":
        args = path + (["--no-match-contract", "^(" + "|".join(r["expect_fail"]) + ")$"] if r["expect_fail"] else [])
        code, out = forge(args)
        p_, f_, s_ = counts(out)
        need(code == 0 and p_ >= 1 and f_ == 0 and s_ == 0, f"{w}: recipe does not pass\n{out[-1500:]}")
        for c in r["expect_fail"]:
            code, out = forge(path + ["--match-contract", f"^{c}$"])
            need(code != 0 and "[FAIL" in out and "invariant_" in out, f"{w}: {c} was expected to fail (the fuzzer should break the invariant)\n{out[-1500:]}")
    else:
        code, out = forge(path)
        p_, f_, s_ = counts(out)
        need(code == 0 and f_ == 0 and s_ >= 1, f"{w}: template must compile and skip without FORK_URL\n{out[-1500:]}")
need(seen == locked[: len(seen)] and set(locked) <= set(seen), "cookbook: recipe ids must match ids.lock (append-only)")
if errors:
    print("\n".join("FAIL " + e for e in errors))
    sys.exit(1)
print(f"cookbook OK: {len(dirs)} recipes" + ("" if shutil.which("forge") else " (forge not found: tests not run)"))
