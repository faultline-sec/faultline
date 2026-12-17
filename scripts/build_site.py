#!/usr/bin/env python3
"""Build the Faultline static site into _site/.

Only puzzles released up to today (UTC) are included, so unreleased puzzles and
their answers never reach the public site. Puzzle N is released on START + (N-1) days.
Answers are stored as salted SHA-256 hashes so the answer isn't readable at a glance.

Campaign levels (campaign/levels/) are permanent, not time-released. Only tiers whose
access is "free" in campaign/tiers.json are bundled, so a future paid pack never ships
in this public build.
"""
import datetime as dt, difflib, hashlib, json, os, re, shutil, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
START = dt.date.fromisoformat(os.environ.get("FAULTLINE_START", "2026-11-26"))
REPO = "https://github.com/faultline-sec/faultline"


def released(today):
    n = (today - START).days + 1
    out = []
    for p in sorted((ROOT / "puzzles").glob("[0-9][0-9][0-9]-*")):
        m = json.loads((p / "puzzle.json").read_text())
        if m["id"] > n:
            continue
        # Puzzles written before the rename carry the old name in their header comment.
        code = (p / m["file"]).read_text().replace("/// Bug Hunt #", "/// Faultline #")
        salt = hashlib.sha256(f"fl-d-{m['id']}".encode()).hexdigest()[:16]
        out.append({
            "id": m["id"], "title": m["title"], "difficulty": m["difficulty"],
            "date": (START + dt.timedelta(days=m["id"] - 1)).isoformat(),
            "code": code, "salt": salt,
            "answers": [hashlib.sha256(f"{salt}:{l}".encode()).hexdigest() for l in m["answer_lines"]],
            "hint": m["hint"], "bug_class": m["bug_class"], "explanation": m["explanation"],
            "proof": f"{REPO}/tree/main/puzzles/{p.name}",
        })
    return out


def hashed(prefix, m, code):
    salt = hashlib.sha256(f"{prefix}-{m['id']}".encode()).hexdigest()[:16]
    return salt, [hashlib.sha256(f"{salt}:{l}".encode()).hexdigest() for l in m["answer_lines"]]


def campaign():
    tiers = json.loads((ROOT / "campaign" / "tiers.json").read_text())
    free = {t["tier"] for t in tiers if t.get("access") == "free"}
    levels = []
    for p in sorted((ROOT / "campaign" / "levels").glob("T[0-9]-[0-9][0-9]-*")):
        m = json.loads((p / "puzzle.json").read_text())
        if m["tier"] not in free:
            continue
        code = (p / m["file"]).read_text()
        salt, answers = hashed("fl-c", m, code)
        levels.append({
            "id": m["id"], "tier": m["tier"], "title": m["title"], "difficulty": m["difficulty"],
            "code": code, "salt": salt, "answers": answers, "hint": m["hint"],
            "bug_class": m["bug_class"], "explanation": m["explanation"],
            "slither_clean": bool(m.get("slither_clean")),
            "proof": f"{REPO}/tree/main/campaign/levels/{p.name}",
        })
    return {"tiers": [t for t in tiers if t["tier"] in free], "levels": levels}


def blitz():
    """Audit Blitz snippets. Shown from the `contract` line; the /// line becomes the prompt."""
    out = []
    for p in sorted((ROOT / "blitz" / "snippets").glob("[VS][0-9][0-9]-*")):
        is_safe = (p / "snippet.json").exists()
        m = json.loads((p / ("snippet.json" if is_safe else "puzzle.json")).read_text())
        lines = (p / m["file"]).read_text().splitlines()
        start = next(i for i, l in enumerate(lines) if l.startswith("contract "))
        spec = next((l[3:].strip() for l in lines[:start] if l.startswith("///")), "")
        salt = hashlib.sha256(f"fl-b-{m['id']}".encode()).hexdigest()[:16]
        keys = ["safe"] if is_safe else [n - start for n in m["answer_lines"]]
        out.append({
            "id": m["id"], "title": m["title"], "spec": spec, "code": "\n".join(lines[start:]), "salt": salt,
            "answers": [hashlib.sha256(f"{salt}:{k}".encode()).hexdigest() for k in keys],
            "tag": m["looks_like"] if is_safe else m["bug_class"], "why": m["why_safe"] if is_safe else m["explanation"],
            "proof": f"{REPO}/tree/main/blitz/snippets/{p.name}",
        })
    return out


def patches():
    """Patch It challenges: the broken contract plus a diff for every candidate patch."""
    norm = lambda t: [re.sub(r"^(contract\s+\w+?)Patch[A-Z]\b", r"\1", l) for l in t.splitlines() if not l.startswith("///")]
    out = []
    for p in sorted((ROOT / "patch" / "challenges").glob("P[0-9][0-9]-*")):
        m = json.loads((p / "patch.json").read_text())
        src = (p / m["file"]).read_text()
        lines = src.splitlines()
        start = next(i for i, l in enumerate(lines) if l.startswith("contract "))
        salt = hashlib.sha256(f"fl-p-{m['id']}".encode()).hexdigest()[:16]
        cands = []
        for c in m["candidates"]:
            diff = [l for l in difflib.unified_diff(norm(src), norm((p / c["file"]).read_text()), n=1, lineterm="")][2:]
            cands.append({"key": c["key"], "label": c["label"], "verdict": c["verdict"], "why": c["why"],
                          "diff": [[l[0], l[1:]] for l in diff]})
        correct = next(c["key"] for c in m["candidates"] if c["verdict"] == "correct")
        out.append({
            "id": m["id"], "title": m["title"], "difficulty": m["difficulty"], "bug_class": m["bug_class"],
            "spec": next((l[3:].strip() for l in lines[:start] if l.startswith("///")), ""),
            "brief": m["brief"], "explanation": m["explanation"], "code": "\n".join(lines[start:]),
            "salt": salt, "answer": hashlib.sha256(f"{salt}:{correct}".encode()).hexdigest(), "candidates": cands,
            "proof": f"{REPO}/tree/main/patch/challenges/{p.name}",
        })
    return out


def main():
    today = dt.date.fromisoformat(sys.argv[1]) if len(sys.argv) > 1 else dt.datetime.now(dt.timezone.utc).date()
    # include tomorrow's puzzle (if already in the repo); the page hides it until 00:00 UTC
    puzzles = released(today + dt.timedelta(days=1))
    site = ROOT / "_site"
    shutil.rmtree(site, ignore_errors=True)
    site.mkdir()
    html = (ROOT / "site" / "index.html").read_text()
    camp = campaign()
    bz, pt = blitz(), patches()
    # The Field Guide only ever describes bug classes that are already public (see guide/classes.json).
    guide = json.loads((ROOT / "guide" / "classes.json").read_text())
    tax = {c["slug"]: c for c in json.loads((ROOT / "taxonomy" / "classes.json").read_text())["classes"]}
    for g in guide:  # stable id, standard mappings and default severity (docs/STANDARDS.md)
        c = tax[g["id"]]
        g.update(cid=c["id"], swc=c["swc"], owasp=c["owasp_sc_top10"], sev=c["default_severity"]["rating"])
    gid = lambda cls: next((g["id"] for g in guide if any(k in cls.lower() for k in g["match"])), None)
    for g in guide:  # how many vulnerable Blitz snippets practise this class (a count, so no snippet is given away)
        g["blitz"] = sum(1 for p in (ROOT / "blitz" / "snippets").glob("V[0-9][0-9]-*") if gid(json.loads((p / "puzzle.json").read_text())["bug_class"]) == g["id"])
    # Benchmark summary for the #benchmark page. Per-case rows stay in the repository: they would name the bug class of archived puzzles.
    bench = None
    res = sorted((ROOT / "benchmark" / "results").glob("v*/results.json"))
    if res:
        r = json.loads(res[-1].read_text())
        bench = {k: r[k] for k in ("version", "as_of", "counts", "any_tool_detected", "tools", "not_run", "classes")}
    # Foundry PoC Cookbook: permanent reference content (reference/cookbook/<NNN>-<slug>/).
    cook = []
    for d in sorted((ROOT / "reference" / "cookbook").glob("[0-9][0-9][0-9]-*")):
        r = json.loads((d / "recipe.json").read_text())
        files = [r["files"]["test"]] + r["files"]["src"]
        r["dir"] = d.name
        r["code"] = [{"path": p, "text": (d / p).read_text()} for p in files]
        cook.append(r)
    # Audit checklists. An item marked "after": "FL-D-NNN" names the bug class of that daily puzzle,
    # so it is left out until the puzzle's release day (the next build after it adds the item).
    day_n = (today - START).days + 1
    checklists = []
    for name in ("lending", "amm", "vault", "bridge", "governance"):
        c = json.loads((ROOT / "reference" / "checklists" / f"{name}.json").read_text())
        c["items"] = [{k: v for k, v in i.items() if k not in ("provenance", "after")} for i in c["items"] if "after" not in i or int(i["after"][-3:]) <= day_n]
        checklists.append(c)
    # Triage "predict the outcome" questions. A question about a daily puzzle ships only once that puzzle's day
    # has passed (strictly before today), so neither today's nor tomorrow's puzzle can be spoiled; the page checks again.
    triage = []
    for q in json.loads((ROOT / "triage" / "predict.json").read_text())["items"]:
        kind, _, key = q["source"].partition(":")
        if kind == "daily" and int(key) >= day_n:
            continue
        salt = hashlib.sha256(f"fl-t-{q['id']}".encode()).hexdigest()[:16]
        triage.append({"id": q["id"], "source": q["source"], "difficulty": q["difficulty"], "stem": q["stem"], "options": q["options"],
                       "salt": salt, "answer": hashlib.sha256(f"{salt}:{q['answer']}".encode()).hexdigest(), "why": q["why"],
                       "assert": q["proof"]["assert"], "proof": f"{REPO}/blob/main/{q['proof']['test']}"})
    data = json.dumps({"start": START.isoformat(), "puzzles": puzzles, "campaign": camp, "blitz": bz, "patch": pt, "guide": guide, "bench": bench, "cook": cook, "checklists": checklists, "triage": triage}, separators=(",", ":"))
    page = html.replace("/*__DATA__*/null", data.replace("</", "<\\/"))
    (site / "index.html").write_text(with_csp(page))
    if (ROOT / "site" / "assets").is_dir():  # fonts, the 3D bundle (built from site/src/scene.js), og image
        shutil.copytree(ROOT / "site" / "assets", site / "assets")
    (site / ".nojekyll").write_text("")
    write_launch_files(site, today)
    print(f"built {len(puzzles)} released puzzle(s) for {today} + {len(camp['levels'])} campaign level(s), {len(bz)} blitz snippet(s), {len(pt)} patch challenge(s), {len(guide)} guide entries, {len(triage)} triage question(s)")


SITE_URL = "https://faultline-sec.github.io/faultline/"


def with_csp(page):
    """Add a Content-Security-Policy meta tag. GitHub Pages cannot send response headers, so the policy
    lives in the page. Inline scripts are allowed by their SHA-256 hash only (no 'unsafe-inline' for
    scripts); the 3D bundle is a same-origin module. Styles keep 'unsafe-inline' because the page uses
    style attributes. frame-ancestors cannot be set from a meta tag."""
    import base64
    hashes = []
    for m in re.finditer(r"<script(?![^>]*\bsrc=)[^>]*>(.*?)</script>", page, re.S):
        digest = base64.b64encode(hashlib.sha256(m.group(1).encode()).digest()).decode()
        hashes.append(f"'sha256-{digest}'")
    policy = "; ".join([
        "default-src 'none'",
        "script-src 'self' " + " ".join(hashes),
        "style-src 'self' 'unsafe-inline'",
        "img-src 'self' data: blob:",
        "font-src 'self'",
        "connect-src 'self'",
        "manifest-src 'self'",
        "base-uri 'none'",
        "form-action 'none'",
        "object-src 'none'",
    ])
    meta = (f'<meta http-equiv="Content-Security-Policy" content="{policy}">\n'
            '<meta name="referrer" content="strict-origin-when-cross-origin">\n')
    assert page.count('<meta charset="utf-8">\n') == 1, "CSP anchor missing"
    return page.replace('<meta charset="utf-8">\n', '<meta charset="utf-8">\n' + meta, 1)


def write_launch_files(site, today):
    """robots.txt, sitemap.xml, a web manifest and a 404 page that sends stray paths back to the app."""
    (site / "robots.txt").write_text(f"User-agent: *\nAllow: /\n\nSitemap: {SITE_URL}sitemap.xml\n")
    (site / "sitemap.xml").write_text(
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        f"  <url><loc>{SITE_URL}</loc><lastmod>{today.isoformat()}</lastmod><changefreq>daily</changefreq></url>\n"
        "</urlset>\n")
    (site / "manifest.webmanifest").write_text(json.dumps({
        "name": "Faultline: smart-contract security training", "short_name": "Faultline",
        "description": "Find the bug the scanner can't. Every challenge is proven by a Foundry exploit test.",
        "start_url": "./", "scope": "./", "display": "standalone", "background_color": "#0c1114", "theme_color": "#0c1114",
        "icons": [{"src": "assets/icon-192.png", "sizes": "192x192", "type": "image/png"},
                  {"src": "assets/icon-512.png", "sizes": "512x512", "type": "image/png"},
                  {"src": "assets/icon.svg", "sizes": "any", "type": "image/svg+xml"}],
    }, indent=1) + "\n")
    # GitHub Pages serves 404.html for unknown paths. The app routes by #hash, so send /faultline/<x> to /faultline/#<x>.
    (site / "404.html").write_text(
        '<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>Faultline</title>'
        '<meta name="robots" content="noindex">'
        "<meta http-equiv=\"Content-Security-Policy\" content=\"default-src 'none'; style-src 'unsafe-inline'; script-src 'sha256-" +
        __import__("base64").b64encode(hashlib.sha256(NOT_FOUND_JS.encode()).digest()).decode() +
        "'\">"
        f'<meta http-equiv="refresh" content="2;url={SITE_URL}"></head>'
        f'<body style="font-family:system-ui;background:#0c1114;color:#eef3f0;padding:40px">'
        f'<p>Page not found. Taking you to <a style="color:#ffb547" href="{SITE_URL}">Faultline</a>.</p>'
        f"<script>{NOT_FOUND_JS}</script></body></html>\n")


NOT_FOUND_JS = ('(function(){var b="/faultline/",p=location.pathname;'
                'if(p.indexOf(b)===0){var r=p.slice(b.length).replace(/^\\/+|\\/+$/g,"");'
                'location.replace(b+(r?"#"+r:"")+location.search.replace(/^\\?$/,""));}})()')


if __name__ == "__main__":
    main()
