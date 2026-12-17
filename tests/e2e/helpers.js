// Shared helpers for the browser tests. The build is made for TODAY (see package.json build:test).
export const TODAY = "2026-12-14";               // puzzle #019; the build also carries #020 (tomorrow), date-gated
export const AT = `${TODAY}T09:00:00Z`;

export const ROUTES = ["", "daily", "19", "3", "campaign", "c/T1-01", "c/T3-01", "blitz", "triage", "patch", "p/P01",
  "guide", "guide/FL-CL-0001", "benchmark", "cookbook", "checklists", "profile", "about", "about/faq", "no-such-page"];

// Open the app at a fixed time with optional saved progress. Collects console errors, page errors and CSP violations.
export async function openApp(page, { hash = "", at = AT, theme = "dark", storage = {} } = {}) {
  const problems = [];
  page.on("console", m => { if (m.type() === "error") problems.push(`console: ${m.text()}`); });
  page.on("pageerror", e => problems.push(`pageerror: ${e.message}`));
  await page.clock.install({ time: new Date(at) });
  await page.addInitScript(([theme, storage]) => {
    try {
      localStorage.setItem("bh:theme", theme);
      for (const [k, v] of Object.entries(storage)) localStorage.setItem(k, JSON.stringify(v));
    } catch { /* storage may be unavailable on about:blank */ }
    document.addEventListener("securitypolicyviolation", e => console.error(`CSP violation: ${e.violatedDirective} ${e.blockedURI}`));
  }, [theme, storage]);
  await page.goto(hash ? `#${hash}` : "./");
  await page.waitForFunction(() => document.querySelector("#app") && document.querySelector("#app").children.length > 0);
  return problems;
}

export const go = async (page, hash) => { await page.evaluate(h => { location.hash = h; }, hash); await page.waitForTimeout(250); };

// Click the correct line of the code block currently shown, using the page's own answer check.
export async function solveSpot(page, itemExpr) {
  return page.evaluate(async expr => {
    const it = (0, eval)(expr); // test-only: resolves e.g. DATA.puzzles.find(...)
    for (const el of document.querySelectorAll(".ln")) if (await check(it, +el.dataset.n)) { el.click(); return +el.dataset.n; }
    return null;
  }, itemExpr);
}
