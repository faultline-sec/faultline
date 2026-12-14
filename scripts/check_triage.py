#!/usr/bin/env python3
"""Check the Triage question bank (triage/predict.json).

  * Schema: every item has an id, a source, a difficulty, a stem, exactly four distinct options,
    an answer index, a proof and a short why.
  * Ids: FL-TQ-NNNN, unique, never reused (triage/ids.lock is append-only).
  * Sources: "blitz:<id>" names a vulnerable Audit Blitz snippet; "daily:<n>" names a daily puzzle
    that is in this repository. The site only shows a daily-based question once that puzzle's day
    has passed (build_site.py and the page both check the date).
  * Proof: the asserted expression is quoted verbatim from the source's Foundry test, so every answer
    is a value a test checks.
  * No old project names and no authorship lines.
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
DIR = ROOT / "triage"
BANNED = re.compile(r"paidonchain|bug[-_ ]hunt|\bclaude\b|anthropic|\bAI\b|omar", re.I)
errors = []
need = lambda ok, msg: ok or errors.append(msg)


def source_dir(src):
    kind, _, key = src.partition(":")
    if kind == "blitz":
        hits = sorted((ROOT / "blitz" / "snippets").glob(f"{key}-*")) if re.fullmatch(r"V\d{2}", key) else []
    elif kind == "daily":
        hits = sorted((ROOT / "puzzles").glob(f"{int(key):03d}-*")) if key.isdigit() else []
    else:
        hits = []
    return hits[0] if len(hits) == 1 else None


data = json.loads((DIR / "predict.json").read_text())
items = data.get("items", [])
ids = [i.get("id") for i in items]
locked = (DIR / "ids.lock").read_text().split()
need(len(set(locked)) == len(locked), "triage ids.lock: duplicate id")
need(len(set(ids)) == len(ids), "triage: duplicate id")
for i in ids:
    need(i in locked, f"triage: {i} is not in ids.lock")
for i in locked:
    need(i in ids, f"triage: locked id {i} was removed (retire it instead of deleting)")

for it in items:
    w = it.get("id", "?")
    need(re.fullmatch(r"FL-TQ-\d{4}", str(w)), f"{w}: id format")
    need(it.get("difficulty") in ("easy", "medium", "hard"), f"{w}: difficulty")
    stem, opts, ans = it.get("stem", ""), it.get("options"), it.get("answer")
    need(isinstance(stem, str) and len(stem) >= 20 and stem.rstrip().endswith("?"), f"{w}: stem must be a question")
    need(isinstance(opts, list) and len(opts) == 4 and all(isinstance(o, str) and o.strip() for o in opts) and len({o.strip().lower() for o in opts}) == 4, f"{w}: exactly four distinct options")
    need(isinstance(ans, int) and 0 <= ans < 4, f"{w}: answer must be an index 0-3")
    need(isinstance(it.get("why"), str) and 20 <= len(it["why"]) <= 400, f"{w}: why (20-400 chars)")
    d = source_dir(str(it.get("source", "")))
    need(d is not None, f"{w}: source {it.get('source')!r} is not a vulnerable Blitz snippet or a daily puzzle in this repo")
    pr = it.get("proof") or {}
    test = ROOT / str(pr.get("test", ""))
    need(test.is_file() and d is not None and d in test.parents, f"{w}: proof.test must be a test file of the source")
    if test.is_file():
        need(isinstance(pr.get("assert"), str) and len(pr["assert"]) >= 10 and pr["assert"] in test.read_text(), f"{w}: proof.assert is not quoted verbatim from {pr.get('test')}")
    p = it.get("provenance") or {}
    need(isinstance(p.get("author"), str) and p["author"].strip() and isinstance(p.get("reviewers"), list)
         and re.fullmatch(r"\d{4}-\d{2}-\d{2}", str(p.get("added", ""))) and re.fullmatch(r"\d+\.\d+\.\d+", str(p.get("since", ""))), f"{w}: provenance")
    text = json.dumps({k: v for k, v in it.items() if k != "proof"})
    need(not BANNED.search(text), f"{w}: old project name or authorship line")

if errors:
    print("\n".join("  FAIL " + e for e in errors))
    sys.exit(1)
print(f"triage OK: {len(items)} predict-the-outcome questions")
