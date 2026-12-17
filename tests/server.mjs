// Minimal static server for the browser tests. It mimics GitHub Pages: the site lives under /faultline/
// and unknown paths get 404.html with status 404. No dependencies.
import { createServer } from "node:http";
import { readFile, stat } from "node:fs/promises";
import { extname, join, normalize } from "node:path";

const ROOT = new URL("../_site/", import.meta.url).pathname, BASE = "/faultline/", PORT = +(process.env.PORT || 4173);
const TYPES = { ".html": "text/html; charset=utf-8", ".js": "text/javascript", ".json": "application/json", ".webmanifest": "application/manifest+json",
  ".xml": "application/xml", ".txt": "text/plain", ".png": "image/png", ".jpg": "image/jpeg", ".svg": "image/svg+xml", ".woff2": "font/woff2" };

createServer(async (req, res) => {
  const path = decodeURIComponent(new URL(req.url, "http://x").pathname);
  if (path === "/faultline") { res.writeHead(301, { Location: BASE }); return res.end(); }
  let file = path.startsWith(BASE) ? normalize(join(ROOT, path.slice(BASE.length))) : null;
  try {
    if (!file || !file.startsWith(ROOT)) throw 0;
    if ((await stat(file)).isDirectory()) file = join(file, "index.html");
    const body = await readFile(file);
    res.writeHead(200, { "Content-Type": TYPES[extname(file)] || "application/octet-stream" });
    res.end(body);
  } catch {
    res.writeHead(404, { "Content-Type": TYPES[".html"] });
    res.end(await readFile(join(ROOT, "404.html")).catch(() => "not found"));
  }
}).listen(PORT, () => console.log(`serving _site on http://127.0.0.1:${PORT}${BASE}`));
