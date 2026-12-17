// Copies the inline <script> blocks of site/index.html into .lint/ so ESLint can check them.
// Line numbers are preserved: each block is padded with blank lines so an error on line N of
// .lint/site-K.js is line N of site/index.html.
import { readFileSync, writeFileSync, mkdirSync, rmSync } from "node:fs";

const html = readFileSync(new URL("../site/index.html", import.meta.url), "utf8");
rmSync(new URL("../.lint/", import.meta.url), { recursive: true, force: true });
mkdirSync(new URL("../.lint/", import.meta.url), { recursive: true });
const re = /<script(?![^>]*\bsrc=)[^>]*>([\s\S]*?)<\/script>/g;
let m, k = 0;
while ((m = re.exec(html))) {
  const before = html.slice(0, m.index + m[0].indexOf(">") + 1).split("\n").length - 1;
  writeFileSync(new URL(`../.lint/site-${++k}.js`, import.meta.url), "\n".repeat(before) + m[1]);
}
if (!k) { console.error("no inline scripts found in site/index.html"); process.exit(1); }
console.log(`extracted ${k} inline script(s) to .lint/`);
