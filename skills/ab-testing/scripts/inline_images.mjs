#!/usr/bin/env node
// Inline the report's screenshots so the HTML file stands alone.
// Usage: node inline_images.mjs <report.html>
// Replaces every src="file:///...(png|jpg|jpeg)" with a data: URI read from
// disk. The same screenshot used twice (today and proposed) is read once.
// Prints how many images were inlined and any that were missing (those keep
// their file path). Node built-ins only.
import fs from "node:fs";

const file = process.argv[2];
if (!file) { console.error("usage: inline_images.mjs <report.html>"); process.exit(1); }
let html = fs.readFileSync(file, "utf8");
const cache = new Map();
const missing = [];
html = html.replace(/(src=")(file:\/\/[^"]+\.(?:png|jpe?g))(")/gi, (all, a, url, b) => {
  const local = decodeURIComponent(url.slice("file://".length));
  if (!cache.has(local)) {
    try {
      const kind = local.toLowerCase().endsWith(".png") ? "png" : "jpeg";
      cache.set(local, `data:image/${kind};base64,` + fs.readFileSync(local).toString("base64"));
    } catch {
      cache.set(local, null);
      missing.push(local);
    }
  }
  return a + (cache.get(local) || url) + b;
});
fs.writeFileSync(file, html);
const done = [...cache.values()].filter(Boolean).length;
console.log(`inlined ${done} image(s)` + (missing.length ? "; missing: " + missing.join(", ") : ""));
