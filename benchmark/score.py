#!/usr/bin/env python3
"""Score the raw tool outputs and write results.json and RESULTS.md.

    python3 benchmark/score.py            # write
    python3 benchmark/score.py --check    # CI: the published results must equal a fresh scoring of the raw outputs

Scoring rule (the same for every tool):
  * A finding counts if the tool rates it Low or higher. Informational and optimisation notes are ignored everywhere.
  * DETECTED: some check reports on a ground-truth line of the vulnerable contract, and the same check does not
    report on the fix site of the fixed twin. A finding's location is everything the tool attaches to it,
    including the enclosing function when the tool names one (this is the generous reading).
  * LINE-LEVEL: the stricter count, using only the most specific lines of a finding (the statement, not its function).
  * FLAGGED BOTH: a check reports on a ground-truth line, but it also reports on the fix. The tool cannot tell
    the bug from its fix, so this is not a detection.
  * MISSED: nothing reported on a ground-truth line.
  * FALSE ALARM: any counted finding on a contract that is verified safe: a fixed twin or a decoy.
  * OFF TARGET: a counted finding on the vulnerable contract that touches no ground-truth line.
"""
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
BENCH = ROOT / "benchmark"
MAN = json.loads((BENCH / "manifest.json").read_text())
TOOLS = json.loads((BENCH / "tools.json").read_text())
OUT = BENCH / "results" / f"v{MAN['version']}"
RAW = OUT / "raw"
SEVERITY = {"slither": {"High": "high", "Medium": "medium", "Low": "low"},
            "semgrep": {"ERROR": "high", "WARNING": "medium"},
            "mythril": {"High": "high", "Medium": "medium", "Low": "low"},
            "aderyn": {"high": "high", "low": "low"}}


def findings(tool, raw, rel):
    """Normalise one tool output to [{check, severity, lines}] for counted findings in the file itself."""
    out = []
    if tool == "slither":
        for d in raw["detectors"]:
            sev = SEVERITY[tool].get(d["impact"])
            els = [e for e in d["elements"] if e.get("file") == rel]
            # Most specific location available: statements, else variables, else the first line of the function or contract.
            nodes = [e for e in els if e["type"] == "node"]
            varz = [e for e in els if e["type"] == "variable"]
            lines = set()
            for e in nodes or varz:
                lines.update(e["lines"])
            if not lines:
                lines = {min(e["lines"]) for e in els if e["lines"]}
            if sev:
                out.append({"check": d["check"], "severity": sev, "lines": sorted(lines), "span": sorted({n for e in els for n in e["lines"]})})
    elif tool == "semgrep":
        for r in raw["results"]:
            sev = SEVERITY[tool].get(r["severity"])
            if sev:
                out.append({"check": r["check_id"], "severity": sev, "lines": list(range(r["start_line"], r["end_line"] + 1))})
    elif tool == "mythril":
        for i in raw.get("issues", []):
            sev = SEVERITY[tool].get(i.get("severity"))
            if sev:
                out.append({"check": f"SWC-{i.get('swc-id')} {i.get('title', '').strip(' .')}", "severity": sev, "lines": [i["lineno"]] if i.get("lineno") else []})
    elif tool == "aderyn":
        for level in ("high", "low"):
            for i in raw[level]:
                out.append({"check": i["detector_name"], "severity": level, "lines": i["lines"]})
    for f in out:
        f.setdefault("span", f["lines"])
    return out


def score_case(tool, case, raw):
    vul = findings(tool, raw["vulnerable"], case["vulnerable"])
    fix = findings(tool, raw["fixed"], case["fixed"])
    ans, site = set(case["answer_lines"]), set(case["fix_lines"])
    on = sorted({f["check"] for f in vul if ans & set(f["span"])})
    still = {f["check"] for f in fix if site & set(f["span"])}
    clean = [c for c in on if c not in still]
    outcome = "detected" if clean else "flagged-both" if on else "missed"
    strict = {f["check"] for f in vul if ans & set(f["lines"])} - {f["check"] for f in fix if site & set(f["lines"])}
    return {"outcome": outcome, "checks": clean or on, "line_level": bool(strict),
            "off_target": sorted({f["check"] for f in vul if not ans & set(f["span"])}),
            "fixed_alarms": sorted({f["check"] for f in fix})}


def build():
    names = {c["id"]: c["name"] for c in json.loads((ROOT / "taxonomy" / "classes.json").read_text())["classes"]}
    ran = [t for t in TOOLS["tools"] if t["status"] == "included"]
    cases = [{k: c[k] for k in ("id", "kind", "subset", "title", "class", "class_slug")} | {"tools": {}} for c in MAN["cases"]]
    decoys = [{k: d[k] for k in ("id", "title", "looks_like")} | {"tools": {}} for d in MAN["decoys"]]
    tools = []
    for t in ran:
        tid = t["id"]
        for c, src in zip(cases, MAN["cases"]):
            c["tools"][tid] = score_case(tid, src, json.loads((RAW / tid / f"{src['id']}.json").read_text()))
        for d, src in zip(decoys, MAN["decoys"]):
            d["tools"][tid] = sorted({f["check"] for f in findings(tid, json.loads((RAW / tid / f"{src['id']}.json").read_text())["file"], src["file"])})
        res = [c["tools"][tid] for c in cases]
        n = lambda pred, rows=None: sum(1 for r in (res if rows is None else rows) if pred(r))
        sub = lambda s: [c["tools"][tid] for c in cases if c["subset"] == s]
        det = lambda r: r["outcome"] == "detected"
        safe_alarms = n(lambda r: r["fixed_alarms"]) + sum(1 for d in decoys if d["tools"][tid])
        tools.append({"id": tid, "name": t["name"], "version": t["version"], "kind": t["kind"], "ci": t["ci"],
                      "cases": len(res), "detected": n(det), "detected_line_level": n(lambda r: r["line_level"]), "flagged_both": n(lambda r: r["outcome"] == "flagged-both"), "missed": n(lambda r: r["outcome"] == "missed"),
                      "standard": {"cases": len(sub("standard")), "detected": n(det, sub("standard"))},
                      "scanner_clean": {"cases": len(sub("scanner-clean")), "detected": n(det, sub("scanner-clean"))},
                      "safe_contracts": len(res) + len(decoys), "false_alarm_contracts": safe_alarms,
                      "fixed_with_alarm": n(lambda r: r["fixed_alarms"]), "decoys_with_alarm": sum(1 for d in decoys if d["tools"][tid]),
                      "off_target_cases": n(lambda r: r["off_target"])})
    classes = []
    for cid in sorted({c["class"] for c in cases}):
        mine = [c for c in cases if c["class"] == cid]
        classes.append({"id": cid, "slug": mine[0]["class_slug"], "name": names[cid], "cases": len(mine),
                        "detected": {t["id"]: sum(1 for c in mine if c["tools"][t["id"]]["outcome"] == "detected") for t in ran},
                        "any_tool": sum(1 for c in mine if any(r["outcome"] == "detected" for r in c["tools"].values()))})
    return {"benchmark": MAN["benchmark"], "version": MAN["version"], "as_of": MAN["as_of"], "solc": TOOLS["solc"],
            "counts": {"cases": len(cases), "standard": sum(c["subset"] == "standard" for c in cases), "scanner_clean": sum(c["subset"] == "scanner-clean" for c in cases), "decoys": len(decoys), "classes": len(classes)},
            "any_tool_detected": sum(1 for c in cases if any(r["outcome"] == "detected" for r in c["tools"].values())),
            "tools": tools, "not_run": [{"id": t["id"], "name": t["name"], "version": t["version"], "why": t["notes"]} for t in TOOLS["tools"] if t["status"] != "included"],
            "classes": classes, "cases": cases, "decoys": decoys}


def pct(a, b):
    return f"{a}/{b} ({round(100 * a / b)}%)" if b else "n/a"


def markdown(r):
    L = [f"# {r['benchmark']} v{r['version']}: results", "",
         f"Corpus as of {r['as_of']}: {r['counts']['cases']} vulnerable/fixed pairs in {r['counts']['classes']} bug classes "
         f"({r['counts']['standard']} standard, {r['counts']['scanner_clean']} built to be scanner-clean) and {r['counts']['decoys']} safe decoys. "
         f"Solidity {r['solc']}. Generated by `benchmark/score.py` from the raw outputs in `raw/`. Method and limits: [benchmark/README.md](../../README.md).", "",
         "## Scorecard", "",
         "| Tool | Version | Detected | Line-level | Standard cases | Scanner-clean cases | Flagged bug and fix alike | False alarms on safe contracts | Off-target findings |",
         "| --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
    for t in r["tools"]:
        L.append(f"| {t['name']} | {t['version']} | {pct(t['detected'], t['cases'])} | {pct(t['detected_line_level'], t['cases'])} | {pct(t['standard']['detected'], t['standard']['cases'])} | {pct(t['scanner_clean']['detected'], t['scanner_clean']['cases'])} | {t['flagged_both']} | {pct(t['false_alarm_contracts'], t['safe_contracts'])} | {t['off_target_cases']} cases |")
    L += ["", f"At least one tool detected {pct(r['any_tool_detected'], r['counts']['cases'])} of the bugs.", "",
          "Detected = a check reports on a ground-truth line of the vulnerable contract (counting the function the tool names) and not on the fix. Line-level = the same, counting only the exact statements a finding points at. Safe contracts = the fixed twins plus the decoys. Only findings rated Low or higher are counted.", ""]
    if r["not_run"]:
        L += ["## Tools not in this version", ""] + [f"- **{t['name']} {t['version']}**: {t['why']}" for t in r["not_run"]] + [""]
    ids = [t["id"] for t in r["tools"]]
    L += ["## By bug class", "", "| Class | Cases | " + " | ".join(t["name"].split(" +")[0] for t in r["tools"]) + " | Any tool |", "| --- | --- | " + " | ".join("---" for _ in ids) + " | --- |"]
    for c in r["classes"]:
        L.append(f"| {c['id']} {c['name']} | {c['cases']} | " + " | ".join(f"{c['detected'][i]}/{c['cases']}" for i in ids) + f" | {c['any_tool']}/{c['cases']} |")
    mark = {"detected": "detected", "flagged-both": "flagged both", "missed": "missed"}
    L += ["", "## By case", "", "| Case | Class | Subset | " + " | ".join(t["name"].split(" +")[0] for t in r["tools"]) + " |", "| --- | --- | --- | " + " | ".join("---" for _ in ids) + " |"]
    for c in r["cases"]:
        cell = lambda x: mark[x["outcome"]] + (f" (`{', '.join(x['checks'])}`)" if x["checks"] else "")
        L.append(f"| {c['id']} {c['title']} | {c['class']} | {c['subset']} | " + " | ".join(cell(c["tools"][i]) for i in ids) + " |")
    L += ["", "## Decoys (verified safe, built to look vulnerable)", "", "| Decoy | Looks like | " + " | ".join(t["name"].split(" +")[0] for t in r["tools"]) + " |", "| --- | --- | " + " | ".join("---" for _ in ids) + " |"]
    for d in r["decoys"]:
        L.append(f"| {d['id']} {d['title']} | {d['looks_like']} | " + " | ".join((f"`{', '.join(d['tools'][i])}`" if d["tools"][i] else "quiet") for i in ids) + " |")
    return "\n".join(L) + "\n"


if __name__ == "__main__":
    r = build()
    js, md = json.dumps(r, indent=1) + "\n", markdown(r)
    if sys.argv[1:] == ["--check"]:
        bad = [n for n, want in (("results.json", js), ("RESULTS.md", md)) if not (OUT / n).exists() or (OUT / n).read_text() != want]
        raws = {t["id"]: len(list((RAW / t["id"]).glob("*.json"))) for t in r["tools"]}
        bad += [f"raw/{t}: {n} files, expected {len(MAN['cases']) + len(MAN['decoys'])}" for t, n in raws.items() if n != len(MAN["cases"]) + len(MAN["decoys"])]
        if bad:
            print("\n".join(f"FAIL benchmark results: {b} does not match a fresh scoring of the raw outputs" for b in bad))
            sys.exit(1)
        print("benchmark results OK: " + ", ".join(f"{t['name'].split(' +')[0]} {t['detected']}/{t['cases']}" for t in r["tools"]))
    else:
        (OUT / "results.json").write_text(js)
        (OUT / "RESULTS.md").write_text(md)
        print(md.split("## By bug class")[0])
