// Live-site health checks, run on a schedule by .github/workflows/site-health.yml. Read-only: they only load
// public pages. A failing run makes GitHub send its usual failed-workflow email; nothing is tracked or posted.
import { test, expect } from "@playwright/test";

const today = () => new Date().toISOString().slice(0, 10);

test("site, assets and launch files respond", async ({ request }) => {
  for (const path of ["", "assets/og.jpg", "assets/arcade3d.js", "assets/geist.woff2", "assets/icon-192.png", "manifest.webmanifest", "robots.txt", "sitemap.xml"]) {
    const r = await request.get(path);
    expect(r.status(), path || "index").toBe(200);
  }
});

test("today's daily puzzle is in the published build and the page has no errors", async ({ page }) => {
  const problems = [];
  page.on("console", m => { if (m.type() === "error") problems.push(m.text()); });
  page.on("pageerror", e => problems.push(e.message));
  await page.goto("./#daily");
  await page.waitForFunction(() => typeof DATA === "object" && document.querySelector("#app").children.length > 0);
  const latest = await page.evaluate(() => DATA.puzzles.map(p => p.date).sort().pop());
  expect(latest, "the newest released puzzle is today's").toBe(today());
  for (const r of ["triage", "campaign", "benchmark", "profile"]) { await page.evaluate(h => { location.hash = h; }, r); await page.waitForTimeout(400); }
  expect(problems).toEqual([]);
});

test("both Zenodo DOIs resolve", async ({ request }) => {
  for (const doi of ["10.5281/zenodo.25171768", "10.5281/zenodo.25171767"]) {
    const r = await request.get(`https://doi.org/${doi}`, { maxRedirects: 5 });
    expect(r.status(), doi).toBe(200);
    expect(r.url(), doi).toContain("zenodo.org");
  }
});
