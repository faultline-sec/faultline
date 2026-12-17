import { defineConfig } from "@playwright/test";

// Checks the published site (no local server, real clock). Used by the site-health workflow.
export default defineConfig({
  testDir: "tests/live",
  timeout: 60_000,
  retries: 2,
  reporter: "list",
  use: { baseURL: process.env.SITE_URL || "https://faultline-sec.github.io/faultline/", browserName: "chromium",
    launchOptions: process.env.PW_CHROMIUM_PATH ? { executablePath: process.env.PW_CHROMIUM_PATH } : {} },
});
