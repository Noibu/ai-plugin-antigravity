#!/usr/bin/env node
// Bumps the plugin version and writes it everywhere it appears.
//
//   node .github/scripts/bump-version.mjs [--since <sha>] [--dry-run]
//
// Run by .github/workflows/version.yml on every push to main. It looks at the
// commits since the last version change in plugin.json (or since <sha>), and
// the bump size comes from tags in those commits' first lines:
//   [major]    2.0.0      [minor]    1.1.0      [release]  1.0.0-beta.4 -> 1.0.0
//   default    1.0.0-beta.4 -> 1.0.0-beta.5, or 1.0.0 -> 1.0.1
// plugin.json is the source of truth. Every other file that contains the old
// version string (README status line, skillVersion tags in the skills) gets
// the new one, and CHANGELOG.md gets the commit subjects.
import { execFileSync } from "node:child_process";
import { readFileSync, writeFileSync, existsSync } from "node:fs";

const args = process.argv.slice(2);
const dry = args.includes("--dry-run");
const sinceIdx = args.indexOf("--since");
let since = sinceIdx >= 0 ? args[sinceIdx + 1] : "";

const git = (...a) => execFileSync("git", a, { encoding: "utf8" }).trim();
const out = (s) => process.env.GITHUB_OUTPUT && !dry && writeFileSync(process.env.GITHUB_OUTPUT, s, { flag: "a" });
const valid = (sha) => {
  if (!sha || /^0+$/.test(sha)) return false;
  try { git("cat-file", "-e", `${sha}^{commit}`); return true; } catch { return false; }
};
// Default start: the last commit that changed the "version" line in plugin.json
// (the previous release commit, or the first commit for the first release).
if (!valid(since)) since = git("log", "-1", "--format=%H", "-G", '"version"', "--", "plugin.json");

const headSubject = git("log", "-1", "--format=%s");
if (/\[skip version\]/i.test(headSubject)) {
  console.log("Skipped: [skip version] in the latest commit's first line.");
  out("version=\n");
  process.exit(0);
}
const subjects = git("log", "--no-merges", "--format=%s", `${since}..HEAD`)
  .split("\n").map((s) => s.trim())
  .filter((s) => s && !/^Release v\d/.test(s));
if (!subjects.length) {
  console.log("Nothing new since the last version change.");
  out("version=\n");
  process.exit(0);
}
const bodies = subjects.join("\n"); // tags count only in first lines

const pj = JSON.parse(readFileSync("plugin.json", "utf8"));
const old = pj.version;
const m = /^(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z-]+)\.(\d+))?$/.exec(old);
if (!m) throw new Error(`plugin.json version "${old}" is not x.y.z or x.y.z-tag.n`);
let [maj, min, pat] = [+m[1], +m[2], +m[3]];
const tag = m[4], n = m[5] ? +m[5] : 0;

let next;
if (/\[major\]/i.test(bodies)) next = `${maj + 1}.0.0`;
else if (/\[minor\]/i.test(bodies)) next = `${maj}.${min + 1}.0`;
else if (/\[release\]/i.test(bodies)) next = tag ? `${maj}.${min}.${pat}` : `${maj}.${min}.${pat + 1}`;
else next = tag ? `${maj}.${min}.${pat}-${tag}.${n + 1}` : `${maj}.${min}.${pat + 1}`;

const textExt = /\.(md|json|sh|js|mjs|html|txt)$/;
const files = git("ls-files").split("\n")
  .filter((f) => textExt.test(f) && !f.startsWith(".github/") && f !== "CHANGELOG.md");
const changed = [];
for (const f of files) {
  const s = readFileSync(f, "utf8");
  if (!s.includes(old)) continue;
  changed.push(f);
  if (!dry) writeFileSync(f, s.split(old).join(next));
}

const date = new Date().toISOString().slice(0, 10);
const clean = (s) => s.replace(/\s*\[(major|minor|release)\]\s*/gi, " ").trim();
const entry = `## ${next} (${date})\n\n${subjects.map((s) => `- ${clean(s)}`).join("\n")}\n`;
const head = "# Changelog\n\nEvery push to main gets a new version automatically.\n";
if (!dry) {
  const prev = existsSync("CHANGELOG.md") ? readFileSync("CHANGELOG.md", "utf8").replace(head, "").trimStart() : "";
  writeFileSync("CHANGELOG.md", `${head}\n${entry}${prev ? "\n" + prev : ""}`);
}
console.log(JSON.stringify({ from: old, to: next, files: changed, entry }, null, 2));
out(`version=${next}\n`);
