import { defineConfig } from "@playwright/test";

// The tests run against a build made for a fixed day (npm run build:test builds 2026-12-14) and set the
// browser clock to that day, so results do not depend on the real date.
export default defineConfig({
  testDir: "tests/e2e",
  timeout: 90_000,
  fullyParallel: true,
  workers: process.env.CI ? 2 : 4,
  retries: process.env.CI ? 1 : 0,
  reporter: process.env.CI ? [["list"], ["html", { open: "never" }]] : "list",
  use: {
    baseURL: "http://127.0.0.1:4173/faultline/",
    browserName: "chromium",
    launchOptions: process.env.PW_CHROMIUM_PATH ? { executablePath: process.env.PW_CHROMIUM_PATH } : {},
    trace: "retain-on-failure",
  },
  webServer: { command: "node tests/server.mjs", url: "http://127.0.0.1:4173/faultline/", reuseExistingServer: !process.env.CI, timeout: 30_000 },
});
