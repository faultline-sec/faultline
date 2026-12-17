import { test, expect } from "@playwright/test";
import { openApp, go } from "./helpers.js";

test("strict CSP: inline scripts by hash only, nothing loaded from other origins", async ({ page }) => {
  const external = [];
  page.on("request", r => { if (!r.url().startsWith("http://127.0.0.1:4173/") && !r.url().startsWith("data:") && !r.url().startsWith("blob:")) external.push(r.url()); });
  const problems = await openApp(page, {});
  await page.waitForTimeout(1500); // let the 3D scene load (same-origin module)
  const csp = await page.getAttribute('meta[http-equiv="Content-Security-Policy"]', "content");
  expect(csp).toContain("default-src 'none'");
  expect(csp).toMatch(/script-src 'self'( 'sha256-[A-Za-z0-9+/=]+')+;/);
  expect(csp).not.toMatch(/script-src[^;]*unsafe-inline/);
  expect(csp).toContain("object-src 'none'");
  for (const r of ["triage", "profile", "benchmark", "about"]) await go(page, r);
  expect(problems).toEqual([]);
  expect(external).toEqual([]);
});

test("links that open a new tab cannot reach back (noopener)", async ({ page }) => {
  await openApp(page, {});
  for (const r of ["", "about", "benchmark", "cookbook", "checklists", "guide", "profile"]) {
    await go(page, r);
    const bad = await page.evaluate(() => [...document.querySelectorAll('a[target="_blank"]')].filter(a => !/noopener/.test(a.rel)).map(a => a.href));
    expect(bad, `#${r}`).toEqual([]);
  }
});

test("launch files: robots, sitemap, manifest, icons", async ({ request }) => {
  const robots = await request.get("robots.txt");
  expect(robots.status()).toBe(200);
  expect(await robots.text()).toContain("Sitemap: https://faultline-sec.github.io/faultline/sitemap.xml");
  const sitemap = await request.get("sitemap.xml");
  expect(await sitemap.text()).toContain("<loc>https://faultline-sec.github.io/faultline/</loc>");
  const manifest = await (await request.get("manifest.webmanifest")).json();
  expect(manifest.short_name).toBe("Faultline");
  for (const i of manifest.icons) expect((await request.get(i.src)).status()).toBe(200);
  expect((await request.get("assets/apple-touch-icon.png")).status()).toBe(200);
});

test("unknown paths fall back to the app (GitHub Pages 404.html)", async ({ page }) => {
  await page.goto("/faultline/triage");
  await page.waitForURL(/\/faultline\/#triage$/);
  await expect(page).toHaveTitle(/Triage/);
});
