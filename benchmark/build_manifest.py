#!/usr/bin/env python3
"""Generate benchmark/manifest.json from the challenges that were public on a given day.

    python3 benchmark/build_manifest.py 2026-12-13        # write
    python3 benchmark/build_manifest.py --check           # CI: the committed manifest must match the repository

A daily puzzle is included only if its release date is on or before the manifest's as_of date,
so the manifest can never contain an unreleased puzzle. Campaign levels, Blitz snippets and
Patch It challenges are permanent public content and are always included.
"""
import datetime as dt
import difflib
import hashlib
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "benchmark" / "manifest.json"
START = dt.date(2026, 11, 26)  # daily puzzle N is released on START + (N - 1) days
VERSION = "0.1.0"


def sha(rel):
    return hashlib.sha256((ROOT / rel).read_bytes()).hexdigest()


def changed_lines(a_rel, b_rel, answer):
    """The fix site: lines of the fixed file that differ from the vulnerable file, plus the
    lines where unchanged ground-truth lines ended up. A check that still reports there
    has not told the fix from the bug."""
    a = (ROOT / a_rel).read_text().splitlines()
    b = (ROOT / b_rel).read_text().splitlines()
    out = []
    for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
        if tag == "equal":
            out += [n - i1 + j1 for n in answer if i1 < n <= i2]
            continue
        rng = range(j1 + 1, j2 + 1) if j2 > j1 else range(max(j1, 1), min(j1 + 1, len(b)) + 1)  # a pure deletion marks its neighbours
        out += [n for n in rng if not b[n - 1].lstrip().startswith(("///", "contract "))]
    return sorted(set(out))


def build(as_of):
    tax = json.loads((ROOT / "taxonomy" / "classes.json").read_text())["classes"]
    guide = json.loads((ROOT / "guide" / "classes.json").read_text())
    by_slug = {c["slug"]: c["id"] for c in tax if c["status"] == "active"}
    overrides = json.loads((ROOT / "benchmark" / "overrides.json").read_text())["answer_lines"]

    def class_id(text):
        slug = next((g["id"] for g in guide if any(k in text.lower() for k in g["match"])), None)
        if slug is None or slug not in by_slug:
            raise SystemExit(f"no taxonomy class for bug class: {text!r}")
        return by_slug[slug], slug

    def pair(cid, kind, d, meta, fixed, subset="standard"):
        rel = lambda f: str((d / f).relative_to(ROOT))
        cls, slug = class_id(meta["bug_class"])
        lines = meta.get("answer_lines") or overrides[cid]["lines"]
        return {"id": cid, "kind": kind, "subset": subset, "title": meta["title"], "class": cls, "class_slug": slug,
                "vulnerable": rel(meta["file"]), "fixed": rel(fixed), "answer_lines": sorted(lines),
                "fix_lines": changed_lines(rel(meta["file"]), rel(fixed), lines),
                "sha256": {"vulnerable": sha(rel(meta["file"])), "fixed": sha(rel(fixed))}}

    cases, decoys = [], []
    for d in sorted((ROOT / "puzzles").glob("[0-9][0-9][0-9]-*")):
        m = json.loads((d / "puzzle.json").read_text())
        if START + dt.timedelta(days=m["id"] - 1) > as_of:
            continue  # not released yet: never listed
        cases.append(pair(f"FL-D-{m['id']:03d}", "daily", d, m, m["fixed"]))
    for d in sorted((ROOT / "campaign" / "levels").glob("T[0-9]-[0-9][0-9]-*")):
        m = json.loads((d / "puzzle.json").read_text())
        cases.append(pair(f"FL-L-{m['id']}", "campaign", d, m, m["fixed"], "scanner-clean" if m.get("slither_clean") else "standard"))
    for d in sorted((ROOT / "blitz" / "snippets").glob("V[0-9][0-9]-*")):
        m = json.loads((d / "puzzle.json").read_text())
        cases.append(pair(f"FL-B-{m['id']}", "blitz", d, m, m["fixed"]))
    for d in sorted((ROOT / "patch" / "challenges").glob("P[0-9][0-9]-*")):
        m = json.loads((d / "patch.json").read_text())
        good = [c for c in m["candidates"] if c["verdict"] == "correct"]
        assert len(good) == 1, d
        cases.append(pair(f"FL-P-{m['id']}", "patch", d, m, good[0]["file"]))
    for d in sorted((ROOT / "blitz" / "snippets").glob("S[0-9][0-9]-*")):
        m = json.loads((d / "snippet.json").read_text())
        rel = str((d / m["file"]).relative_to(ROOT))
        decoys.append({"id": f"FL-B-{m['id']}", "kind": "decoy", "title": m["title"], "file": rel, "looks_like": m["looks_like"], "sha256": sha(rel)})
    return {"benchmark": "Faultline Beat the Scanner", "version": VERSION, "as_of": as_of.isoformat(),
            "about": "Every case is a vulnerable contract with an exploit test and a fixed twin on which the same exploit fails. answer_lines are the bug's lines in the vulnerable file; fix_lines are the changed lines in the fixed file. Decoys are verified-safe contracts that look vulnerable.",
            "counts": {"cases": len(cases), "decoys": len(decoys)}, "cases": cases, "decoys": decoys}


if __name__ == "__main__":
    if sys.argv[1:] == ["--check"]:
        have = json.loads(OUT.read_text())
        as_of = dt.date.fromisoformat(have["as_of"])
        errs = []
        if as_of > dt.datetime.now(dt.timezone.utc).date():
            errs.append("as_of is in the future")
        want = build(as_of)
        if have != want:
            errs.append("manifest.json does not match the repository (regenerate it, or a listed file changed)")
        for c in have["cases"]:
            if c["kind"] == "daily" and START + dt.timedelta(days=int(c["id"][-3:]) - 1) > as_of:
                errs.append(f"{c['id']} was not released on {as_of}")
            if not c["answer_lines"]:
                errs.append(f"{c['id']} has no answer lines")
        if errs:
            print("\n".join("FAIL benchmark manifest: " + e for e in errs))
            sys.exit(1)
        print(f"benchmark manifest OK: {len(have['cases'])} cases + {len(have['decoys'])} decoys as of {have['as_of']}")
    else:
        m = build(dt.date.fromisoformat(sys.argv[1]))
        OUT.write_text(json.dumps(m, indent=1) + "\n")
        print(f"wrote {OUT.relative_to(ROOT)}: {m['counts']}")
