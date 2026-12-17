import { test, expect } from "@playwright/test";
import { openApp, go, solveSpot } from "./helpers.js";

test("today's puzzle is shown, tomorrow's stays locked until 00:00 UTC", async ({ page }) => {
  await openApp(page, { hash: "daily" });
  const ids = await page.evaluate(() => ({ today: DATA.puzzles.find(p => p.date === todayUTC()).id, max: Math.max(...DATA.puzzles.map(p => p.id)) }));
  expect(ids).toEqual({ today: 19, max: 19 }); // the build carries #020, the page drops it before its date
  await expect(page.locator("main")).toContainText("#19");
  const tomorrow = await page.evaluate(() => document.documentElement.innerHTML.includes("Faultline #020")); // carried in the build data
  expect(tomorrow).toBe(true);
  await go(page, "20");
  await expect(page.locator("main")).not.toContainText("Faultline #020"); // its code is never rendered before its day
});

test("tomorrow's puzzle appears one second after midnight UTC", async ({ page }) => {
  await openApp(page, { hash: "daily", at: "2026-12-15T00:00:01Z" });
  expect(await page.evaluate(() => DATA.puzzles.find(p => p.date === todayUTC()).id)).toBe(20);
});

test("solving today's daily records a win and starts a streak", async ({ page }) => {
  await openApp(page, { hash: "daily" });
  expect(await solveSpot(page, "DATA.puzzles.find(p => p.date === todayUTC())")).not.toBeNull();
  await expect(page.locator(".nextm").first()).toBeVisible();
  const s = await page.evaluate(() => JSON.parse(localStorage.getItem("bh:stats")));
  expect(s).toMatchObject({ streak: 1, solved: 1, lastWin: "2026-12-14" });
});

test("three wrong clicks end the daily without a win", async ({ page }) => {
  await openApp(page, { hash: "daily" });
  for (const n of [1, 2, 3]) { await page.click(`.ln[data-n="${n}"]`); await page.waitForTimeout(150); }
  const st = await page.evaluate(() => JSON.parse(localStorage.getItem("bh:p19")));
  expect(st).toMatchObject({ won: false, over: true });
});
