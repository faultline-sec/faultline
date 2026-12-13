#!/usr/bin/env python3
"""Check the standards in docs/STANDARDS.md that a machine can check."""
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
errors = []


def need(ok, msg):
    if not ok:
        errors.append(msg)


def load(rel):
    return json.loads((ROOT / rel).read_text())


def provenance(p, where):
    need(isinstance(p, dict), f"{where}: provenance missing")
    if not isinstance(p, dict):
        return
    need(isinstance(p.get("author"), str) and p["author"].strip(), f"{where}: provenance.author")
    need(isinstance(p.get("reviewers"), list) and all(isinstance(r, str) and r.strip() for r in p["reviewers"]), f"{where}: provenance.reviewers")
    need(re.fullmatch(r"\d{4}-\d{2}-\d{2}", str(p.get("added", ""))), f"{where}: provenance.added")
    need(re.fullmatch(r"\d+\.\d+\.\d+", str(p.get("since", ""))), f"{where}: provenance.since")


sev = load("taxonomy/severity.json")
levels = ["High", "Medium", "Low"]
need(sev["ratings"] == ["Critical", "High", "Medium", "Low", "Info"], "severity: ratings")
for i in levels:
    for l in levels:
        need(sev["matrix"].get(i, {}).get(l) in sev["ratings"][:4], f"severity: matrix {i}/{l}")

tax = load("taxonomy/classes.json")
guide = load("guide/classes.json")
classes = tax["classes"]
ids = [c["id"] for c in classes]
slugs = [c["slug"] for c in classes]
need(len(set(ids)) == len(ids), "taxonomy: duplicate id")
need(len(set(slugs)) == len(slugs), "taxonomy: duplicate slug")
locked = (ROOT / "taxonomy" / "ids.lock").read_text().split()
need(len(set(locked)) == len(locked), "ids.lock: duplicate id")
for i in locked:
    need(i in ids, f"taxonomy: locked id {i} was removed (retire it instead)")
for i in ids:
    need(i in locked, f"taxonomy: {i} is not in ids.lock")
need(ids == locked[: len(ids)], "taxonomy: ids must stay in ids.lock order")
guide_slugs = {g["id"] for g in guide}
for c in classes:
    w = c["id"]
    need(re.fullmatch(r"FL-CL-\d{4}", c["id"]), f"{w}: id format")
    need(c.get("status") in ("active", "retired"), f"{w}: status")
    if c.get("status") == "active":
        need(c["slug"] in guide_slugs, f"{w}: slug {c['slug']} has no guide entry")
    need(all(re.fullmatch(r"SWC-1\d{2}", s) for s in c.get("swc", [None])), f"{w}: swc")
    need(all(re.fullmatch(r"SC(0[1-9]|10):2026", s) for s in c.get("owasp_sc_top10", [None])), f"{w}: owasp_sc_top10")
    d = c.get("default_severity", {})
    need(d.get("impact") in levels and d.get("likelihood") in levels, f"{w}: default_severity")
    if d.get("impact") in levels and d.get("likelihood") in levels:
        need(d.get("rating") == sev["matrix"][d["impact"]][d["likelihood"]], f"{w}: rating does not match the matrix")
    provenance(c.get("provenance"), w)
active = {c["slug"] for c in classes if c.get("status") == "active"}
for g in sorted(guide_slugs - active):
    need(False, f"guide entry {g} has no taxonomy class")

schema = load("taxonomy/finding.schema.json")
need(set(schema["required"]) <= set(schema["properties"]), "finding schema: required fields")
rubric = load("taxonomy/rubric.json")
need(rubric["max"] == 2 * len(rubric["criteria"]), "rubric: max")
for c in rubric["criteria"]:
    need(set(c["scores"]) == {"0", "1", "2"}, f"rubric: {c['id']} scores")

version = (ROOT / "VERSION").read_text().strip()
need(re.fullmatch(r"\d+\.\d+\.\d+", version), "VERSION: not semver")
need(f"## {version} " in (ROOT / "CHANGELOG.md").read_text(), f"CHANGELOG.md: no entry for {version}")

if shutil.which("forge"):
    cmd = ["forge", "test", "--match-path", "templates/challenge-v2/test/*"]
    if os.environ.get("SOLC"):
        cmd += ["--use", os.environ["SOLC"]]
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    out = r.stdout + r.stderr
    need(r.returncode == 0 and "[PASS] test_solved" in out and "0 failed" in out, "templates/challenge-v2: reference solution does not pass\n" + out[-1500:])
else:
    print("forge not found: skipped the template test")

if errors:
    print("\n".join("FAIL " + e for e in errors))
    sys.exit(1)
print(f"standards OK: {len(classes)} classes, version {version}")
