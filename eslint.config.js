import js from "@eslint/js";
import globals from "globals";

export default [
  { ignores: ["node_modules/", "_site/", "out/", "cache/", "site/assets/", "test-results/", "playwright-report/"] },
  js.configs.recommended,
  {
    // The page's own JavaScript (extracted from site/index.html by scripts/extract_js.mjs).
    files: [".lint/**/*.js"],
    languageOptions: { ecmaVersion: 2023, sourceType: "script", globals: { ...globals.browser } },
    rules: {
      "no-unused-vars": ["error", { args: "none", varsIgnorePattern: "^_", caughtErrors: "none" }],
      "no-empty": ["error", { allowEmptyCatch: true }],
      eqeqeq: ["error", "smart"],
      "no-implied-eval": "error",
      "no-new-func": "error",
      "no-script-url": "error",
    },
  },
  {
    // Source of the 3D scene bundled into site/assets/arcade3d.js.
    files: ["site/src/**/*.js"],
    languageOptions: { ecmaVersion: 2023, sourceType: "module", globals: { ...globals.browser } },
  },
  {
    files: ["tests/**/*.{js,mjs}", "scripts/**/*.mjs", "*.config.{js,mjs}", "eslint.config.js"],
    languageOptions: { ecmaVersion: 2023, sourceType: "module", globals: { ...globals.node, ...globals.browser } },
  },
  {
    // Functions of the page that the browser tests call inside page.evaluate().
    files: ["tests/e2e/**/*.js", "tests/live/**/*.js"],
    languageOptions: { globals: Object.fromEntries(["DATA", "GUIDE", "TRIAGE", "todayUTC", "check", "sha", "triPool", "triDeck", "triSecs",
      "mastery", "parseProgress", "writeProgress", "readProgress"].map(k => [k, "readonly"])) },
  },
];
