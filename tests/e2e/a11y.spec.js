import { test, expect } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";
import { openApp, go } from "./helpers.js";

const PAGES = ["", "daily", "campaign", "c/T1-01", "blitz", "triage", "patch", "p/P01", "guide", "benchmark", "cookbook", "checklists", "profile", "about"];

for (const theme of ["dark", "light"]) {
  test(`no serious or critical accessibility issues · ${theme}`, async ({ page }) => {
    await openApp(page, { theme });
    const found = [];
    for (const r of PAGES) {
      await go(page, r);
      await page.waitForTimeout(400);
      const res = await new AxeBuilder({ page }).withTags(["wcag2a", "wcag2aa", "wcag21a", "wcag21aa"]).analyze();
      for (const v of res.violations.filter(v => v.impact === "serious" || v.impact === "critical"))
        found.push(`#${r} ${v.id} (${v.impact}): ${v.nodes.length} node(s) e.g. ${v.nodes[0].target.join(" ")}`);
    }
    expect(found).toEqual([]);
  });
}
