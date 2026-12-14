#!/usr/bin/env python3
"""Run the pinned tools on every case and save their raw output.

    python3 benchmark/run.py slither            # one or more tool ids; no argument = every included tool
    python3 benchmark/run.py --check slither    # re-run and compare with the published raw output (used by CI)

Each tool runs on one file at a time, from the repository root: the vulnerable contract and its
fixed twin for a case, the single contract for a decoy. Output goes to
benchmark/results/v<version>/raw/<tool>/<case>.json as {"vulnerable": ..., "fixed": ...} or {"file": ...}.

Paths to the tools can be set with SLITHER, SEMGREP, SEMGREP_RULES, MYTH, ADERYN and SOLC.
"""
import concurrent.futures
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
BENCH = ROOT / "benchmark"
MAN = json.loads((BENCH / "manifest.json").read_text())
TOOLS = {t["id"]: t for t in json.loads((BENCH / "tools.json").read_text())["tools"]}
RAW = BENCH / "results" / f"v{MAN['version']}" / "raw"
SOLC = os.environ.get("SOLC")


def clean(text):
    """Make output machine-independent: no absolute paths."""
    return text.replace(str(ROOT) + "/", "").replace(str(ROOT), ".")


def slither(rel):
    cmd = [os.environ.get("SLITHER", "slither"), rel, "--compile-force-framework", "solc", "--json", "-"]
    if SOLC:
        cmd += ["--solc", SOLC]
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    data = json.loads(clean(r.stdout))
    if not data.get("success"):
        raise RuntimeError(f"slither failed on {rel}: {data.get('error')}")
    # Keep what the tool reported; drop the fields that only repeat it as formatted text.
    dets = [{k: v for k, v in d.items() if k not in ("markdown", "first_markdown_element", "id")} for d in data.get("results", {}).get("detectors", [])]
    for d in dets:
        d["elements"] = [{"type": e.get("type"), "name": e.get("name"), "lines": e.get("source_mapping", {}).get("lines", []),
                          "file": e.get("source_mapping", {}).get("filename_relative")} for e in d.get("elements", [])]
    return {"success": True, "detectors": sorted(dets, key=lambda d: (d["check"], d.get("description", "")))}


def semgrep(rel):
    rules = os.environ.get("SEMGREP_RULES", "semgrep-smart-contracts/solidity/security")
    cmd = [os.environ.get("SEMGREP", "semgrep"), "scan", "--config", rules, "--metrics=off", "--disable-version-check", "--json", rel]
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    data = json.loads(clean(r.stdout))
    if rel not in data.get("paths", {}).get("scanned", []):
        raise RuntimeError(f"semgrep did not scan {rel}: {r.stderr[-400:]}")
    # Rule text (messages, metadata) is CC BY-NC-SA and is not republished here.
    res = [{"check_id": x["check_id"].split(".")[-1], "severity": x["extra"].get("severity"), "start_line": x["start"]["line"], "end_line": x["end"]["line"]} for x in data["results"]]
    return {"version": data.get("version"), "results": sorted(res, key=lambda x: (x["check_id"], x["start_line"])), "errors": [e.get("type") for e in data.get("errors", [])]}


def mythril(rel):
    env = dict(os.environ)
    if SOLC:
        env["PATH"] = str(pathlib.Path(SOLC).parent) + os.pathsep + env["PATH"]
    cmd = [os.environ.get("MYTH", "myth"), "analyze", rel, "-o", "json", "--execution-timeout", "60"]
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, env=env, timeout=900)
    line = next((l for l in reversed(r.stdout.splitlines()) if l.startswith("{")), None)
    if line is None:
        raise RuntimeError(f"mythril produced no JSON on {rel}: {r.stderr[-400:]}")
    data = json.loads(clean(line))
    for i in data.get("issues", []):  # the transaction sequence embeds the full bytecode; not needed to score
        i.pop("tx_sequence", None)
        i.pop("code", None)
    data["issues"] = sorted(data.get("issues", []), key=lambda i: (i.get("swc-id", ""), i.get("lineno") or 0, i.get("title", "")))
    return data


def aderyn(rel):
    with tempfile.TemporaryDirectory() as tmp:
        tmp = pathlib.Path(tmp)
        (tmp / "src").mkdir()
        shutil.copy(ROOT / rel, tmp / "src" / pathlib.Path(rel).name)
        (tmp / "foundry.toml").write_text('[profile.default]\nsrc = "src"\nsolc = "0.8.24"\n')
        env = dict(os.environ)
        if SOLC:
            env["PATH"] = str(pathlib.Path(SOLC).parent) + os.pathsep + env["PATH"]
        r = subprocess.run([os.environ.get("ADERYN", "aderyn"), ".", "--output", "report.json", "--skip-update-check"], cwd=tmp, capture_output=True, text=True, env=env, timeout=300)
        if not (tmp / "report.json").exists():
            raise RuntimeError(f"aderyn produced no report on {rel}: {(r.stdout + r.stderr)[-600:]}")
        data = json.loads((tmp / "report.json").read_text())
    keep = lambda issues: [{"detector_name": i.get("detector_name"), "title": i.get("title"), "lines": sorted(x.get("line_no") for x in i.get("instances", []))} for i in issues]
    return {"files": data.get("files_summary", {}).get("total_source_units"), "high": keep(data.get("high_issues", {}).get("issues", [])), "low": keep(data.get("low_issues", {}).get("issues", []))}


RUNNERS = {"slither": slither, "semgrep": semgrep, "mythril": mythril, "aderyn": aderyn}


def run_item(tool, item):
    fn = RUNNERS[tool]
    if item["kind"] == "decoy":
        return item["id"], {"file": fn(item["file"])}
    return item["id"], {"vulnerable": fn(item["vulnerable"]), "fixed": fn(item["fixed"])}


def main():
    args = sys.argv[1:]
    check = "--check" in args
    tools = [a for a in args if not a.startswith("--")] or [t for t, v in TOOLS.items() if v["status"] == "included"]
    items = MAN["cases"] + MAN["decoys"]
    bad = 0
    for tool in tools:
        out = RAW / tool
        out.mkdir(parents=True, exist_ok=True)
        with concurrent.futures.ThreadPoolExecutor(max_workers=int(os.environ.get("JOBS", "2"))) as ex:
            for cid, data in ex.map(lambda it: run_item(tool, it), items):
                text = json.dumps(data, indent=1, sort_keys=True) + "\n"
                f = out / f"{cid}.json"
                if check:
                    if not f.exists() or f.read_text() != text:
                        print(f"FAIL benchmark: {tool} output for {cid} differs from the published raw output")
                        bad += 1
                else:
                    f.write_text(text)
        print(f"{tool}: {'checked' if check else 'ran'} {len(items)} items")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
