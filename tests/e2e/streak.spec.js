import { test, expect } from "@playwright/test";
import { openApp, solveSpot } from "./helpers.js";

const win = async (page, stats, rest) => {
  const storage = { "bh:stats": stats, ...(rest ? { "bh:rest": rest } : {}) };
  await openApp(page, { hash: "daily", storage });
  expect(await solveSpot(page, "DATA.puzzles.find(p => p.date === todayUTC())")).not.toBeNull();
  await page.waitForTimeout(300);
  return page.evaluate(() => ({ stats: JSON.parse(localStorage.getItem("bh:stats")), rest: JSON.parse(localStorage.getItem("bh:rest")),
    notes: [...document.querySelectorAll(".nextm")].map(x => x.textContent) }));
};

test("a win the day after extends the streak; day 7 earns a rest day", async ({ page }) => {
  const r = await win(page, { streak: 6, best: 6, solved: 6, lastWin: "2026-12-13" });
  expect(r.stats.streak).toBe(7);
  expect(r.rest).toMatchObject({ held: 1, earned: 1 });
  expect(r.notes.join(" ")).toContain("7-day streak");
});

test("one missed day is covered by a held rest day", async ({ page }) => {
  const r = await win(page, { streak: 4, best: 4, solved: 4, lastWin: "2026-12-12" }, { held: 1, earned: 1, used: [] });
  expect(r.stats.streak).toBe(5);
  expect(r.rest).toEqual({ held: 0, earned: 1, used: ["2026-12-13"] });
});

test("two missed days with one rest day restart the streak", async ({ page }) => {
  const r = await win(page, { streak: 9, best: 9, solved: 9, lastWin: "2026-12-11" }, { held: 1, earned: 1, used: [] });
  expect(r.stats.streak).toBe(1);
  expect(r.stats.best).toBe(9);
  expect(r.rest.held).toBe(1);
});

test("rest days are capped at two", async ({ page }) => {
  const r = await win(page, { streak: 6, best: 6, solved: 6, lastWin: "2026-12-13" }, { held: 2, earned: 2, used: [] });
  expect(r.stats.streak).toBe(7);
  expect(r.rest.held).toBe(2);
});
