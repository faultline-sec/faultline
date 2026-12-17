import { test, expect } from "@playwright/test";
import { openApp, go } from "./helpers.js";

test("mastery grid: weakest first, levels from real results, today's unsolved daily never counted", async ({ page }) => {
  await openApp(page, { hash: "profile", storage: {
    "bh:p3": { guesses: [7], won: true, over: true },
    "bh:c:T1-01": { misses: [], cleared: true, revealed: false },
    "bh:pt:P02": { picks: ["C", "B"], solved: true },
  } });
  const m = await page.evaluate(() => {
    const today = DATA.puzzles.find(p => p.date === todayUTC());
    const all = mastery();
    return { tiles: document.querySelectorAll(".mt").length, n: all.length, levels: all.map(x => x.level),
      todayCounted: all.some(x => x.next && x.next.href === "#" + today.id), solved: all.filter(x => x.sv).length };
  });
  expect(m.tiles).toBe(m.n);
  expect(m.solved).toBeGreaterThan(0);
  expect(m.todayCounted).toBe(false);
  expect([...m.levels].sort((a, b) => a - b)).toEqual(m.levels); // weakest first
});

test("every result screen carries exactly one Next line", async ({ page }) => {
  await openApp(page, { hash: "c/T1-01", storage: { "bh:c:T1-01": { misses: [], cleared: true, revealed: false }, "bh:pt:P02": { picks: ["C"], solved: true } } });
  expect(await page.locator(".nextm").count()).toBe(1);
  await go(page, "p/P02");
  expect(await page.locator(".nextm").count()).toBe(1);
  await expect(page.locator(".nextm")).toContainText("Daily Hunt #19"); // today's daily is still open
});

test("display names: The Ladder and Hotfix, with the old links unchanged", async ({ page }) => {
  await openApp(page, {});
  const nav = await page.evaluate(() => [...document.querySelectorAll("#nav a")].map(a => [a.textContent, a.getAttribute("href")]));
  expect(nav).toContainEqual(["The Ladder", "#campaign"]);
  expect(nav).toContainEqual(["Hotfix", "#patch"]);
});
