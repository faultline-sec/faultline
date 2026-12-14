#!/usr/bin/env python3
"""Verify every Faultline challenge before it can be published.

A puzzle passes only if ALL checks pass:
  1. Metadata: puzzle.json has the required fields and answer lines exist.
  2. Diff: the fixed contract differs from the vulnerable one ONLY on the answer
     lines (plus the contract name), so the answer is exactly what fixes the bug.
  3. Tests: `forge test` for the puzzle passes. Each puzzle's test suite must prove
     that the exploit WORKS on the vulnerable version, FAILS on the fixed version,
     and that normal behaviour works on BOTH.
  4. Slither: the fixed version has no high/medium findings, and every high/medium
     finding on the vulnerable version sits on an answer line (no second bug).
  5. Campaign "Beat the Scanner" levels (slither_clean: true): Slither reports NO
     high, medium or low finding on the vulnerable contract, so the bug can only be
     found by reasoning about the business logic.

  6. Audit Blitz: vulnerable snippets (V..) pass checks 1-4. Safe snippets (S..) must have
     attack tests that FAIL to break them (test_attackFails*), normal-use tests, and no
     high/medium Slither finding.
  7. Patch It: every candidate patch is its own contract. The tests must prove the declared
     verdict of each one: the correct patch stops the exploit and keeps normal use working
     (and is Slither-clean); each wrong patch demonstrably leaves the exploit open, breaks
     honest use, or opens a new bug. Exactly one candidate may be correct.

Usage: python3 scripts/verify.py [dir ...]   (default: everything: daily, campaign, blitz, patch)
Env: SOLC=/path/to/solc to use a local compiler binary.
"""
import difflib, json, os, re, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REQUIRED = ["id", "title", "difficulty", "file", "fixed", "answer_lines", "bug_class", "hint", "explanation"]
SOLC = os.environ.get("SOLC")


def fail(p, msg):
    print(f"  FAIL [{p.name}] {msg}")
    return False


def strip_name(lines):
    # The contract name legitimately differs (Vault vs VaultFixed), and doc-comment
    # header lines (///) may differ (the fixed file says it is the reference fix).
    out = []
    for l in lines:
        l = re.sub(r"^(\s*contract\s+)\w+", r"\1X", l)
        out.append("///" if l.lstrip().startswith("///") else l)
    return out


def check_meta(p, meta):
    missing = [k for k in REQUIRED if k not in meta]
    if missing:
        return fail(p, f"puzzle.json missing {missing}")
    src = (p / meta["file"]).read_text().splitlines()
    if not meta["answer_lines"] or any(not 1 <= n <= len(src) for n in meta["answer_lines"]):
        return fail(p, "answer_lines out of range")
    if any(not src[n - 1].strip() for n in meta["answer_lines"]):
        return fail(p, "an answer line is blank")
    return True


def check_diff(p, meta):
    a = strip_name((p / meta["file"]).read_text().splitlines())
    b = strip_name((p / meta["fixed"]).read_text().splitlines())
    ans = set(meta["answer_lines"])
    # Declared, justified additions (e.g. a new state variable or a pull-payment function the
    # fix needs) may be inserted after the listed vulnerable lines. Each needs a reason.
    extra = {}
    for add in meta.get("fix_additions", []):
        if not add.get("reason"):
            return fail(p, "every fix_additions entry needs a reason")
        extra[add["after_line"]] = add["reason"]
    sm = difflib.SequenceMatcher(None, a, b, autojunk=False)
    touched = False
    for tag, i1, i2, j1, j2 in sm.get_opcodes():
        if tag == "equal":
            continue
        touched = True
        if tag in ("replace", "delete"):
            bad = [n for n in range(i1 + 1, i2 + 1) if n not in ans]
            if bad:
                return fail(p, f"fixed version changes non-answer lines {bad}")
        else:  # pure insertion between vulnerable lines i1 and i1+1
            if not ({i1, i1 + 1} & ans) and i1 not in extra:
                return fail(p, f"fixed version inserts code away from the answer (after line {i1})")
    if not touched:
        return fail(p, "fixed version is identical to the vulnerable one")
    return True


def forge(p):
    cmd = ["forge", "test", "--match-path", f"{p.relative_to(ROOT)}/test/*"]
    if SOLC:
        cmd += ["--use", SOLC]
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    out = r.stdout + r.stderr
    if r.returncode != 0 or "0 failed" not in out:
        print(out[-2000:])
        return None
    return re.findall(r"\[PASS\] (\w+)", out)


def check_safe(p, meta):
    if not (p / meta["file"]).exists() or not meta.get("looks_like") or not meta.get("why_safe"):
        return fail(p, "snippet.json needs file, looks_like and why_safe")
    names = forge(p)
    if names is None:
        return fail(p, "forge tests failed")
    if not any(n.startswith("test_attackFails") for n in names) or not any("normal" in n.lower() for n in names):
        return fail(p, "a safe snippet needs test_attackFails* and normal-use tests")
    try:
        found = slither(p / meta["file"])
    except Exception as e:
        return fail(p, f"slither error: {e}")
    if found:
        return fail(p, f"safe snippet has Slither findings: {[(c, i) for c, i, _ in found]}")
    return True


NEED = {"correct": ["exploitStopped", "normalUse"], "exploit": ["exploitStillWorks"], "breaks": ["breaksHonestUse"], "newbug": ["newBug"]}


def check_patch(p, meta):
    cands = meta.get("candidates", [])
    if len(cands) < 3 or sum(c["verdict"] == "correct" for c in cands) != 1:
        return fail(p, "need at least 3 candidates and exactly one correct")
    vuln = strip_name((p / meta["file"]).read_text().splitlines())
    for c in cands:
        if c["verdict"] not in NEED or not c.get("label") or not c.get("why"):
            return fail(p, f"candidate {c.get('key')}: needs a known verdict, a label and a why")
        if strip_name((p / c["file"]).read_text().splitlines()) == vuln:
            return fail(p, f"candidate {c['key']} is identical to the vulnerable contract")
    names = forge(p)
    if names is None:
        return fail(p, "forge tests failed")
    if "test_exploitWorksOnVulnerable" not in names or "test_normalUseVulnerable" not in names:
        return fail(p, "needs test_exploitWorksOnVulnerable and test_normalUseVulnerable")
    for c in cands:
        missing = [f"test_{c['key']}_{n}" for n in NEED[c["verdict"]] if f"test_{c['key']}_{n}" not in names]
        if missing:
            return fail(p, f"candidate {c['key']} ({c['verdict']}) lacks passing tests {missing}")
        if c["verdict"] == "correct":
            try:
                found = slither(p / c["file"])
            except Exception as e:
                return fail(p, f"slither error: {e}")
            if found:
                return fail(p, f"correct patch has Slither findings: {[(x, i) for x, i, _ in found]}")
    return True


def check_tests(p):
    cmd = ["forge", "test", "--match-path", f"{p.relative_to(ROOT)}/test/*"]
    if SOLC:
        cmd += ["--use", SOLC]
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    out = r.stdout + r.stderr
    if r.returncode != 0 or "0 failed" not in out:
        print(out[-2000:])
        return fail(p, "forge tests failed")
    names = re.findall(r"\[PASS\] (\w+)", out)
    need = ["exploitWorksOnVulnerable", "exploitFailsOnFixed"]
    if not all(any(n in x for x in names) for n in need) or not any("normal" in x.lower() for x in names):
        return fail(p, "test suite must include exploitWorksOnVulnerable, exploitFailsOnFixed and normal-use tests")
    return True


def slither(path, include_low=False):
    cmd = ["slither", str(path), "--compile-force-framework", "solc", "--json", "-", "--exclude-informational", "--exclude-optimization"]
    if not include_low:
        cmd.append("--exclude-low")
    if SOLC:
        cmd += ["--solc", SOLC]
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    data = json.loads(r.stdout or "{}")
    if not data.get("success"):
        raise RuntimeError(data.get("error") or r.stderr[-1000:])
    found = []
    for d in data.get("results", {}).get("detectors", []):
        lines = set()
        for el in d.get("elements", []):
            sm = el.get("source_mapping", {})
            if Path(sm.get("filename_absolute", "")).resolve() == Path(path).resolve():
                lines.update(sm.get("lines", []))
        found.append((d["check"], d["impact"], lines))
    return found


def check_slither(p, meta):
    try:
        fixed = slither(p / meta["fixed"])
        vuln = slither(p / meta["file"])
    except Exception as e:
        return fail(p, f"slither error: {e}")
    if fixed:
        return fail(p, f"fixed version still has findings: {[(c, i) for c, i, _ in fixed]}")
    if meta.get("slither_clean"):
        try:
            noisy = slither(p / meta["file"], include_low=True)
        except Exception as e:
            return fail(p, f"slither error: {e}")
        if noisy:
            return fail(p, f"slither_clean level, but Slither reports: {[(c, i, sorted(l)) for c, i, l in noisy]}")
    ans = set(meta["answer_lines"])
    for check, impact, lines in vuln:
        if not (lines & ans):
            return fail(p, f"possible second bug: {check} ({impact}) on lines {sorted(lines)}")
    return True


def main():
    dirs = [Path(d) for d in sys.argv[1:]] or (sorted((ROOT / "puzzles").glob("[0-9][0-9][0-9]-*"))
                                               + sorted((ROOT / "campaign" / "levels").glob("T[0-9]-[0-9][0-9]-*"))
                                               + sorted((ROOT / "blitz" / "snippets").glob("[VS][0-9][0-9]-*"))
                                               + sorted((ROOT / "patch" / "challenges").glob("P[0-9][0-9]-*")))
    ok_all = True
    for p in dirs:
        p = p.resolve()
        if (p / "snippet.json").exists():
            meta = json.loads((p / "snippet.json").read_text())
            ok = check_safe(p, meta)
            print(f"{'PASS' if ok else 'FAIL'} {p.name}: {meta.get('title')} [safe: attacks fail, Slither clean]")
            ok_all &= ok
            continue
        if (p / "patch.json").exists():
            meta = json.loads((p / "patch.json").read_text())
            ok = check_patch(p, meta)
            print(f"{'PASS' if ok else 'FAIL'} {p.name}: {meta.get('title')} [{len(meta.get('candidates', []))} patches verified]")
            ok_all &= ok
            continue
        meta = json.loads((p / "puzzle.json").read_text())
        ok = check_meta(p, meta) and check_diff(p, meta) and check_tests(p) and check_slither(p, meta)
        tag = " [slither: 0 findings]" if ok and meta.get("slither_clean") else ""
        print(f"{'PASS' if ok else 'FAIL'} {p.name}: {meta.get('title')}{tag}")
        ok_all &= ok
    std = ROOT / "scripts" / "check_standards.py"  # ids, taxonomy, severity scale, test template (docs/STANDARDS.md)
    if std.exists() and len(sys.argv) == 1:
        ok_all &= subprocess.run([sys.executable, str(std)], cwd=ROOT).returncode == 0
    book = ROOT / "scripts" / "check_cookbook.py"  # Foundry PoC Cookbook: metadata, conventions, every recipe runs
    if book.exists() and len(sys.argv) == 1:
        ok_all &= subprocess.run([sys.executable, str(book)], cwd=ROOT).returncode == 0
    ck = ROOT / "scripts" / "check_checklists.py"  # audit checklists: schema, append-only ids, references, spoiler gating
    if ck.exists() and len(sys.argv) == 1:
        ok_all &= subprocess.run([sys.executable, str(ck)], cwd=ROOT).returncode == 0
    tri = ROOT / "scripts" / "check_triage.py"  # Triage questions: schema, append-only ids, sources, proofs quoted from the tests
    if tri.exists() and len(sys.argv) == 1:
        ok_all &= subprocess.run([sys.executable, str(tri)], cwd=ROOT).returncode == 0
    bench = ROOT / "benchmark"  # the case list matches the repository, Slither's output is reproduced, the scores follow from the raw outputs
    if (bench / "manifest.json").exists() and len(sys.argv) == 1:
        for cmd in (["build_manifest.py", "--check"], ["run.py", "--check", "slither"], ["score.py", "--check"]):
            ok_all &= subprocess.run([sys.executable, str(bench / cmd[0])] + cmd[1:], cwd=ROOT).returncode == 0
    sys.exit(0 if ok_all else 1)


if __name__ == "__main__":
    main()
