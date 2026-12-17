import { test, expect } from "@playwright/test";
import { openApp } from "./helpers.js";

const maxDailyInPool = page => page.evaluate(() => {
  const ids = triPool().map(q => q.srcKey || q.key).filter(k => /^d\d+$/.test(k)).map(k => +k.slice(1));
  return Math.max(...ids);
});

test("never uses today's or tomorrow's daily (spoiler gate around midnight UTC)", async ({ page }) => {
  await openApp(page, { hash: "triage", at: "2026-12-14T23:59:59Z" });
  expect(await maxDailyInPool(page)).toBe(18);
});

test("after midnight the newest past daily joins, tomorrow's still never does", async ({ page }) => {
  await openApp(page, { hash: "triage", at: "2026-12-15T00:00:01Z" });
  expect(await maxDailyInPool(page)).toBe(19);
});

test("Ladder levels and Hotfix challenges join the pool only once cleared or solved", async ({ page, context }) => {
  await openApp(page, { hash: "triage" });
  let pool = await page.evaluate(() => triPool().map(q => q.key));
  expect(pool.some(k => k.startsWith("c") || k.startsWith("p"))).toBe(false);
  page = await context.newPage();
  await openApp(page, { hash: "triage", storage: { "bh:c:T1-01": { misses: [], cleared: true, revealed: false }, "bh:pt:P02": { picks: ["A"], solved: true } } });
  pool = await page.evaluate(() => triPool().map(q => q.key));
  expect(pool).toContain("cT1-01");
  expect(pool).toContain("pP02");
  const classes = await page.evaluate(() => triPool().filter(q => q.type === "class").every(q => GUIDE.some(g => g.id === q.cls)));
  expect(classes).toBe(true);
});

test("a run mixes question types and never repeats a source", async ({ page }) => {
  await openApp(page, { hash: "triage" });
  const decks = await page.evaluate(() => Array.from({ length: 50 }, () => triDeck().map(q => [q.type, q.srcKey || q.key])));
  for (const d of decks) {
    expect(d.length).toBe(10);
    expect(new Set(d.map(x => x[1])).size).toBe(10);
    let run = 1, worst = 1;
    for (let i = 1; i < d.length; i++) { run = d[i][0] === d[i - 1][0] ? run + 1 : 1; worst = Math.max(worst, run); }
    expect(worst).toBeLessThanOrEqual(2);
  }
});

test("timers: base seconds plus a bump for long contracts", async ({ page }) => {
  await openApp(page, { hash: "triage" });
  const secs = await page.evaluate(() => [
    triSecs({ type: "class", item: { code: "a\n".repeat(10) } }),
    triSecs({ type: "spot", item: { code: "a\n".repeat(50) } }),
    triSecs({ type: "fix", item: { code: "a\n".repeat(20) } }),
    triSecs({ type: "predict", code: { code: "a\n".repeat(16) } }),
  ]);
  expect(secs).toEqual([30, 65, 65, 46]);
});

test("countdown ticks, turns amber then red, and the clock running out costs a life", async ({ page }) => {
  await openApp(page, { hash: "triage" });
  await page.click("#go");
  const secs = parseInt(await page.textContent("#tleft"), 10);
  await page.clock.runFor((secs - 8) * 1000);
  await expect(page.locator("#tleft")).toHaveClass(/warn/);
  await page.clock.runFor(4000);
  await expect(page.locator("#tleft")).toHaveClass(/crit/);
  await page.clock.runFor(6000);
  await expect(page.locator("#fbk")).toContainText("Out of time");
  expect(await page.locator("#lives svg.gone").count()).toBe(1);
});

test("untimed runs: no clock, no speed bonus, separate best", async ({ page }) => {
  await openApp(page, { hash: "triage" });
  await page.check("#untimed");
  await page.click("#go");
  await expect(page.locator("#tleft")).toHaveText("untimed");
  for (let i = 0; i < 12; i++) {
    if (!(await page.locator("#next").count())) {
      const btn = page.locator("#opts button[data-i]").first();
      if (await btn.count()) await btn.click(); else await page.click('.ln[data-n="1"]');
    }
    const label = await page.textContent("#next");
    await page.click("#next");
    if (label.includes("results")) break;
  }
  const t = await page.evaluate(() => JSON.parse(localStorage.getItem("bh:tri")));
  expect(t.best).toBe(0);
  expect(t.runs).toBe(0);
  expect(t.untimedRuns).toBe(1);
  expect(t.untimedBest % 25).toBe(0); // 100 x combo (x1.25 steps), never a speed bonus
});

test("projector mode widens the page on desktop and is hidden on phones", async ({ page }) => {
  await page.setViewportSize({ width: 1440, height: 900 });
  await openApp(page, { hash: "triage" });
  await page.check("#proj");
  await page.click("#go");
  expect(await page.evaluate(() => document.querySelector("main").getBoundingClientRect().width)).toBeGreaterThan(1200);
  await page.setViewportSize({ width: 390, height: 844 });
  await openApp(page, { hash: "triage" });
  await expect(page.locator(".projopt")).toBeHidden();
});

test("predict questions: every shipped answer hash matches one option", async ({ page }) => {
  await openApp(page, { hash: "triage" });
  const bad = await page.evaluate(async () => {
    const out = [];
    for (const t of TRIAGE) {
      let hits = 0;
      for (let i = 0; i < 4; i++) if (await sha(t.salt + ":" + i) === t.answer) hits++;
      if (hits !== 1) out.push(t.id);
    }
    return out;
  });
  expect(bad).toEqual([]);
});
