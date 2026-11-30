// Stop hook logic (Noibu plugin), run by keep-cards-visible.sh with Node.
// Node, not python3: the plugin already needs Node for its MCP bridge, and
// python3 on a Mac without the developer tools opens an install dialog.
//
// Runs when the agent is about to end its turn:
// 1. Cards: Antigravity folds everything up to the last tool step into
//    "Worked for ...". A card embedded before that step disappears unless the
//    final response embeds it again.
// 2. Follow-up: after the user answers an ask_question pick, the answer should
//    end with the next ask_question (until the user picks Done or skips).
// 3. Offer: a report (card, or the A/B or accessibility report file) should end
//    with its clickable follow-up.
// If any is missing, send the agent back once per user answer. Prints
// {"decision":"stop"} in every other case, including any error (fails open).
"use strict";
const fs = require("fs");
const path = require("path");

const STOP = '{"decision":"stop"}';

function main(input) {
  let hook;
  try { hook = JSON.parse(input); } catch (e) { return STOP; }
  if (hook.terminationReason !== "NO_TOOL_CALL") return STOP;
  // Scheduled runs have nobody to answer a question.
  if (/scheduled run/i.test(input)) return STOP;
  const tp = hook.transcriptPath, cid = hook.conversationId;
  if (!tp || !cid || !fs.existsSync(tp)) return STOP;

  const lines = fs.readFileSync(tp, "utf8").split("\n");
  let start = -1;
  lines.forEach((l, i) => { if (l.includes('"USER_INPUT"')) start = i; });
  if (start < 0) return STOP;
  const steps = [];
  for (const l of lines.slice(start)) {
    if (!l.trim()) continue;
    try { steps.push(JSON.parse(l)); } catch (e) { /* skip */ }
  }

  const plugin = path.basename(process.env.PLUGIN_ROOT || process.cwd());
  const raw = JSON.stringify(steps);
  if (!plugin || (!raw.includes("plugins/" + plugin + "/") && !raw.includes(plugin + "_mcp"))) return STOP;

  const embedRe = /<agent-embed\s+src="([^"]+)"/g;
  const embeds = (s) => Array.from((s || "").matchAll(embedRe), (m) => m[1]);
  const tools = (d) => {
    const c = d.tool_calls;
    if (!c) return [];
    if (typeof c === "string") return c.trim() && c.trim() !== "[]" ? ["?"] : [];
    return c.map((x) => x.name || "?");
  };

  const responses = [];
  steps.forEach((d, i) => { if (d.type === "PLANNER_RESPONSE") responses.push([i, d]); });
  if (!responses.length) return STOP;
  const [fi, final] = responses[responses.length - 1];
  if (tools(final).length) return STOP;

  // The last answer to an ask_question in this turn, if any.
  let answerAt = -1, answer = "";
  steps.slice(0, fi).forEach((d, i) => {
    const m = /\bA1:\s*(.*)/.exec(d.content || "");
    if (d.type !== "PLANNER_RESPONSE" && m) { answerAt = i; answer = m[1].trim(); }
  });
  let foldAt = -1;
  steps.slice(0, fi).forEach((d, i) => {
    if (d.type === "ERROR_MESSAGE") foldAt = i;
    else if (d.type === "PLANNER_RESPONSE" && tools(d).some((t) => t !== "ask_question")) foldAt = i;
  });
  const done = /^(user skipped|skip|done|not right now|no thanks|not now)\b/i.test(answer || "");
  const ftxt = (final.content || "").replace(/\s+$/, "");
  // A short "Reply **share**..." line ends a turn on purpose; a plain-text
  // question (an email address, a channel name) is a fine place to stop after a pick.
  const replies = ftxt.includes("Reply **") && ftxt.length < 400;
  const asks = ftxt.replace(/[*_]+$/, "").endsWith("?") || replies;
  // Only for turns that showed a Noibu card or report, not for setup chats.
  const shownTurn = responses.some(([, d]) => embeds(d.content).length > 0);
  const needQuestion = answerAt >= 0 && !done && !asks && shownTurn;
  // A report with no clickable follow-up. A question typed as text does not count.
  const asked = responses.some(([, d]) => tools(d).includes("ask_question"));
  const first = (steps[0] && steps[0].content) || "";
  const reportAt = (responses.find(([, d]) => (d.content || "").includes("file:///")) || [-1])[0];
  const fileReport = /ab-test-opportunity-finder|accessibility-audit/.test(first) &&
    ftxt.includes("file:///") && answerAt < reportAt;
  const offered = responses.some(([i, d]) => i >= reportAt && tools(d).includes("ask_question"));
  const needOffer = !replies && ((answerAt < 0 && !asked && embeds(ftxt).length > 0) || (fileReport && !offered));

  // Cards still on screen after the turn ends: embedded in any response after
  // the last folding step (the final response included).
  const visible = new Set();
  responses.forEach(([i, d]) => { if (i > foldAt) embeds(d.content).forEach((s) => visible.add(s)); });
  const missing = [];
  if (!needQuestion) {
    responses.slice(0, -1).forEach(([i, d]) => {
      if (i > foldAt) return;
      for (const src of embeds(d.content)) {
        // Supporting cards in scratch/ fold with the text they belong to.
        if (src.includes("/scratch/")) continue;
        if (!visible.has(src) && !missing.includes(src)) missing.push(src);
      }
    });
  }

  const parts = [];
  if (needQuestion) {
    parts.push("You answered the user's pick but ended without the follow-up question. Call ask_question now with the next options the skill defines (2 to 4 options; add Done if only one is left)." +
      (missing.length ? " Make that call in the same response as the lines below." : " Write no other text."));
  }
  if (needOffer) {
    parts.push("You showed the report but did not offer the follow-up the skill defines (a question typed as text gives the user nothing to click). Call the ask_question tool now with the follow-up options of the skill (for store-pulse: the three prefetched threads and Not right now; for ab-test-opportunity-finder: which tests to create as Noibu drafts; for accessibility-audit: Draft pull requests, Create tickets, Not now). Write no other text.");
  }
  if (missing.length) {
    const embedLines = missing.map((s) => '<agent-embed src="' + s + '"></agent-embed>').join(" ");
    parts.push("These cards are in the part of this turn that Antigravity folds into Worked for ... when you finish, so the user would lose them: " + embedLines + ". In your next response, write a --- line, the label All findings from this scan: (or a short label for the card) and exactly these embed lines. Do not rewrite the card files or repeat the rest of your answer.");
  }
  if (!parts.length) return STOP;

  // One nudge per user answer (key = step of that answer), so it can't loop.
  const stateDir = process.env.PLUGIN_DATA || process.env.TMPDIR || "/tmp";
  const mark = path.join(stateDir, "noibu-stopcheck-" + cid + "-" + (start + 1) + "-" + answerAt);
  if (fs.existsSync(mark)) return STOP;
  try { fs.mkdirSync(stateDir, { recursive: true }); fs.writeFileSync(mark, ""); } catch (e) { return STOP; }
  return JSON.stringify({ decision: "continue", reason: "Before you finish: " + parts.join(" ") });
}

let input = "";
process.stdin.setEncoding("utf8");
process.stdin.on("data", (c) => { input += c; });
process.stdin.on("end", () => {
  let out = STOP;
  try { out = main(input); } catch (e) { out = STOP; }
  process.stdout.write(out + "\n");
});
