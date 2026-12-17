import { test, expect } from "@playwright/test";
import { openApp } from "./helpers.js";

const file = data => JSON.stringify({ format: "faultline-progress", version: 1, exported_at: "2026-12-14T10:00:00Z", data });
const parse = (page, data) => page.evaluate(t => { const r = parseProgress(t); return { error: r.error || null, keys: Object.keys(r.data || {}).sort(), skipped: r.skipped || 0, data: r.data || null }; }, file(data));

const STATS = { streak: 2, best: 3, solved: 4, lastWin: "2026-12-13" };
const VALID = {
  "bh:stats": STATS,
  "bh:p5": { guesses: [7, 12], won: true, over: true },
  "bh:c:T1-01": { misses: [3], cleared: true, revealed: false },
  "bh:blitz": { best: 900, runs: 3, bestStreak: 4, cleared: false },
  "bh:pt:P01": { picks: ["B", "C"], solved: true },
  "bh:ck:lending": ["FL-CK-0002", "FL-CK-0001"],
  "bh:rest": { held: 1, earned: 2, used: ["2026-12-01"] },
  "bh:tri": { best: 1200, runs: 2, bestCombo: 3, untimedBest: 400, untimedRuns: 1, types: { spot: [3, 4], class: [1, 2], fix: [0, 0], predict: [2, 2] } },
  "bh:theme": "light",
};

test("a full valid export is accepted, key by key", async ({ page }) => {
  await openApp(page, { hash: "profile" });
  const r = await parse(page, VALID);
  expect(r.error).toBeNull();
  expect(r.skipped).toBe(0);
  expect(r.keys).toEqual(Object.keys(VALID).sort());
  expect(r.data["bh:ck:lending"]).toEqual(["FL-CK-0001", "FL-CK-0002"]);
});

test("an older Triage record without the untimed fields still imports", async ({ page }) => {
  await openApp(page, { hash: "profile" });
  const r = await parse(page, { "bh:tri": { best: 500, runs: 2, bestCombo: 3, types: { spot: [1, 2], class: [0, 0], fix: [0, 0], predict: [1, 1] } } });
  expect(r.data["bh:tri"]).toMatchObject({ untimedBest: 0, untimedRuns: 0 });
});

const MALFORMED = {
  "won but not over": ["bh:p5", { guesses: [1], won: true, over: false }],
  "too many guesses": ["bh:p5", { guesses: [1, 2, 3, 4], won: false, over: true }],
  "negative streak": ["bh:stats", { ...STATS, streak: -1 }],
  "bad lastWin": ["bh:stats", { ...STATS, lastWin: "yesterday" }],
  "rest over cap": ["bh:rest", { held: 3, earned: 3, used: [] }],
  "rest bad date": ["bh:rest", { held: 1, earned: 1, used: ["2026-13-40"] }],
  "triage right > seen": ["bh:tri", { ...VALID["bh:tri"], types: { ...VALID["bh:tri"].types, spot: [5, 1] } }],
  "triage extra type": ["bh:tri", { ...VALID["bh:tri"], types: { ...VALID["bh:tri"].types, extra: [0, 0] } }],
  "triage string best": ["bh:tri", { ...VALID["bh:tri"], best: "1200" }],
  "patch duplicate pick": ["bh:pt:P01", { picks: ["A", "A"], solved: false }],
  "checklist bad id": ["bh:ck:lending", ["FL-CK-1", "x"]],
  "theme value": ["bh:theme", "neon"],
};
for (const [name, [key, value]] of Object.entries(MALFORMED)) {
  test(`rejects malformed entry: ${name}`, async ({ page }) => {
    await openApp(page, { hash: "profile" });
    const r = await parse(page, { "bh:stats": STATS, [key]: value });
    if (key === "bh:stats") { expect(r.keys).not.toContain("bh:stats"); }
    else { expect(r.keys).toEqual(["bh:stats"]); expect(r.skipped).toBe(1); }
  });
}

test("unknown keys and foreign files are ignored or refused", async ({ page }) => {
  await openApp(page, { hash: "profile" });
  const r = await parse(page, { "bh:stats": STATS, "bh:evil": { x: 1 }, "other": 1 });
  expect(r.keys).toEqual(["bh:stats"]);
  const bad = await page.evaluate(() => parseProgress('{"format":"something-else","version":1,"data":{}}'));
  expect(bad.error).toBeTruthy();
  const junk = await page.evaluate(() => parseProgress("not json"));
  expect(junk.error).toBeTruthy();
});

test("merge keeps the better result; replace overwrites everything", async ({ page }) => {
  await openApp(page, { hash: "profile", storage: {
    "bh:rest": { held: 2, earned: 2, used: ["2026-12-05"] },
    "bh:tri": { best: 2000, runs: 9, bestCombo: 1, types: { spot: [1, 9], class: [0, 0], fix: [0, 0], predict: [0, 0] } },
    "bh:blitz": { best: 50, runs: 1, bestStreak: 1, cleared: false },
  } });
  const merged = await page.evaluate(t => { writeProgress(parseProgress(t).data, false); return readProgress(); }, file(VALID));
  expect(merged["bh:rest"]).toEqual({ held: 2, earned: 2, used: ["2026-12-01", "2026-12-05"] });
  expect(merged["bh:tri"]).toMatchObject({ best: 2000, runs: 9, bestCombo: 3, untimedBest: 400 });
  expect(merged["bh:tri"].types.spot).toEqual([1, 9]);
  expect(merged["bh:blitz"].best).toBe(900);
  const replaced = await page.evaluate(t => { writeProgress(parseProgress(t).data, true); return readProgress(); },
    file({ "bh:stats": STATS }));
  expect(Object.keys(replaced).filter(k => k !== "bh:theme")).toEqual(["bh:stats"]);
});
