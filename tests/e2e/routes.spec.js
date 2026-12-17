import { test, expect } from "@playwright/test";
import { openApp, go, ROUTES } from "./helpers.js";

const SIZES = { "desktop-1440": [1440, 900], "desktop-1280": [1280, 800], "desktop-1261": [1261, 800], "mobile-390": [390, 844] };

for (const theme of ["dark", "light"]) {
  for (const [name, [width, height]] of Object.entries(SIZES)) {
    test(`every route renders cleanly · ${theme} · ${name}`, async ({ page }) => {
      await page.setViewportSize({ width, height });
      const problems = await openApp(page, { theme });
      for (const r of ROUTES) {
        await go(page, r);
        const overflow = await page.evaluate(() => document.documentElement.scrollWidth - innerWidth);
        expect(overflow, `horizontal overflow on #${r}`).toBeLessThanOrEqual(0);
        await expect(page.locator("#app")).not.toBeEmpty();
        if (width > 1260) {
          const nav = await page.evaluate(() => {
            const n = document.querySelector("#nav"), links = [...n.querySelectorAll("a")];
            return { over: n.scrollWidth - n.clientWidth, rows: new Set(links.map(a => Math.round(a.getBoundingClientRect().top))).size };
          });
          expect(nav.over, `header nav overflows on #${r}`).toBeLessThanOrEqual(0);
          expect(nav.rows, `header nav wraps on #${r}`).toBe(1);
        }
      }
      expect(problems).toEqual([]);
    });
  }
}

test("theme toggle switches and persists", async ({ page }) => {
  await openApp(page, { theme: "dark" });
  await page.click("#themebtn");
  await expect(page.locator("html")).toHaveAttribute("data-theme", "light");
  expect(await page.evaluate(() => localStorage.getItem("bh:theme"))).toBe("light");
});
