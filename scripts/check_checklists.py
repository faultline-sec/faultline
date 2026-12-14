#!/usr/bin/env python3
"""Check the per-protocol audit checklists (reference/checklists/).

  * Schema: every checklist and item has the required fields; questions end with "?".
  * Ids: FL-CK-NNNN, unique across all checklists, never reused (reference/checklists/ids.lock is append-only).
  * References: class_ids are active classes in taxonomy/classes.json; cookbook_ids are existing recipes.
  * Solodit: the link is built from solodit_query with the one template below.
  * No spoilers: an item that uses a word pair from the bug-class name of a daily puzzle that is not released yet must carry
    "after": "FL-D-NNN" for that puzzle (the site then shows it only from that day). "after" may only
    name a puzzle that is in this repository.
  * No old project names and no authorship lines.
"""
import datetime as dt
import json
import pathlib
import re
import sys
import urllib.parse

ROOT = pathlib.Path(__file__).resolve().parent.parent
DIR = ROOT / "reference" / "checklists"
START = dt.date(2026, 11, 26)  # daily puzzle N is released on START + (N - 1) days
SOLODIT = "https://solodit.cyfrin.io/?s="
LISTS = ["lending", "amm", "vault", "bridge", "governance"]
BANNED = re.compile(r"paidonchain|bug[-_ ]hunt|\bclaude\b|anthropic|\bAI\b|omar", re.I)
errors = []
need = lambda ok, msg: ok or errors.append(msg)

STOP = {"a", "an", "the", "of", "in", "on", "with", "without", "inside", "instead", "to", "by", "for", "and", "or", "not", "is", "missing", "wrong"}


def words(s):
    return [w for w in re.split(r"[^a-z0-9]+", s.lower().replace("abi.", "")) if w]


def pairs(s):
    """Adjacent word pairs of a bug-class name, e.g. 'first-depositor attack' -> {'first depositor', 'depositor attack'}."""
    w = words(s)
    return {f"{a} {b}" for a, b in zip(w, w[1:]) if a not in STOP and b not in STOP}


tax = {c["id"]: c for c in json.loads((ROOT / "taxonomy" / "classes.json").read_text())["classes"]}
recipes = {json.loads(p.read_text())["id"] for p in (ROOT / "reference" / "cookbook").glob("*/recipe.json")}
puzzles = {}
for p in (ROOT / "puzzles").glob("[0-9][0-9][0-9]-*/puzzle.json"):
    m = json.loads(p.read_text())
    puzzles[f"FL-D-{m['id']:03d}"] = (START + dt.timedelta(days=m["id"] - 1), pairs(m["bug_class"]))
today = dt.datetime.now(dt.timezone.utc).date()
future = {k: v for k, v in puzzles.items() if v[0] > today}

locked = (DIR / "ids.lock").read_text().split()
need(len(set(locked)) == len(locked), "checklists ids.lock: duplicate id")
seen = []
for name in LISTS:
    f = DIR / f"{name}.json"
    if not f.exists():
        errors.append(f"checklists: {name}.json missing")
        continue
    raw = f.read_text()
    need(not BANNED.search(raw), f"checklists {name}: contains an old project name or an authorship line")
    d = json.loads(raw)
    need(d.get("checklist") == name, f"checklists {name}: 'checklist' must be {name}")
    for k in ("title", "about"):
        need(isinstance(d.get(k), str) and d[k].strip(), f"checklists {name}: {k}")
    need(re.fullmatch(r"\d+\.\d+\.\d+", str(d.get("version", ""))), f"checklists {name}: version")
    need(d.get("status") in ("community review open", "reviewed"), f"checklists {name}: status")
    need(isinstance(d.get("items"), list) and d["items"], f"checklists {name}: no items")
    for it in d.get("items", []):
        w = f"checklists {name} {it.get('id')}"
        seen.append(it.get("id"))
        need(re.fullmatch(r"FL-CK-\d{4}", str(it.get("id", ""))), f"{w}: id format")
        need(isinstance(it.get("question"), str) and it["question"].strip().endswith("?"), f"{w}: question must end with '?'")
        need(isinstance(it.get("why_it_matters"), str) and len(it["why_it_matters"]) > 20, f"{w}: why_it_matters")
        need(isinstance(it.get("what_to_look_for"), list) and it["what_to_look_for"] and all(isinstance(x, str) and x.strip() for x in it["what_to_look_for"]), f"{w}: what_to_look_for")
        for c in it.get("class_ids", None) if isinstance(it.get("class_ids"), list) else [None]:
            need(c in tax and tax[c]["status"] == "active", f"{w}: unknown or retired class {c}")
        for r in it.get("cookbook_ids", None) if isinstance(it.get("cookbook_ids"), list) else [None]:
            need(r in recipes, f"{w}: unknown recipe {r}")
        q = it.get("solodit_query", "")
        need(isinstance(q, str) and q.strip() and it.get("solodit") == SOLODIT + urllib.parse.quote(q), f"{w}: solodit link must be built from solodit_query")
        p = it.get("provenance", {})
        need(isinstance(p.get("author"), str) and p["author"].strip() and isinstance(p.get("reviewers"), list)
             and all(isinstance(x, str) and x.strip() for x in p["reviewers"])
             and re.fullmatch(r"\d{4}-\d{2}-\d{2}", str(p.get("added", ""))) and re.fullmatch(r"\d+\.\d+\.\d+", str(p.get("since", ""))), f"{w}: provenance")
        after = it.get("after")
        need(after is None or after in puzzles, f"{w}: after must name a daily puzzle in this repository")
        text = " ".join(words(json.dumps({k: it.get(k) for k in ("question", "why_it_matters", "what_to_look_for", "solodit_query")})))
        for pid, (day, prs) in future.items():
            hit = sorted(x for x in prs if f" {x} " in f" {text} ")
            if hit:
                need(after is not None and after >= pid, f"{w}: mentions {hit}, the bug class of {pid} (released {day}); add \"after\": \"{pid}\"")
need(len(set(seen)) == len(seen), "checklists: duplicate item id")
need(seen == locked[: len(seen)] and set(locked) <= set(seen), "checklists: item ids must match ids.lock in order (append-only; retire, never delete or renumber)")
if errors:
    print("\n".join("FAIL " + e for e in errors))
    sys.exit(1)
gated = sum(1 for _ in [1 for name in LISTS for it in json.loads((DIR / f"{name}.json").read_text())["items"] if it.get("after")])
print(f"checklists OK: {len(LISTS)} checklists, {len(seen)} items ({gated} shown only after their puzzle's release)")
