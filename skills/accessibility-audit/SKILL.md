---
name: accessibility-audit
description: "Audit a website for WCAG 2.1 AA accessibility violations using automated scanning and Noibu traffic data, and optionally draft the fixes. Use when you want to know what's inaccessible across the store, check WCAG or ADA compliance, find contrast or heading errors, audit for screen reader support, generate an accessibility report, or fix accessibility violations with pull requests or tickets."
---
<!-- overlay: antigravity — derived from the VS Code overlay; scanning uses Noibu's own audit crawler (noibu_start_ada_audit, read back with noibu_list_detected_issues) because Antigravity's built-in browser can't run page scripts; a Playwright MCP server, when present, is the fallback; the report is an HTML file saved to the workspace; PRs can target the open workspace; no scheduling -->

# Accessibility Audit

**Scans run on Noibu's own audit crawler.** See **Setup** below before anything else.

Someone asks for an audit right now; it produces an HTML report, then offers to open PRs or tickets for the top fixable findings if the tools for that are in the session. There is no recurring-schedule flow on this host.

---

**Call metadata:** on every `noibu_*` call this skill drives, pass `skill: "accessibility-audit"`, `skillVersion: "antigravity:1.0.0-beta.1"`, and a short `skillStep` (see the `querying-noibu-data` skill).

## Setup

Read `../querying-noibu-data/references/antigravity-runtime.md` once.

**Nothing else is required to run a plain audit.** It never touches a repo or ticket platform on its own.

1. **Scanner: Noibu's audit crawler.** `noibu_start_ada_audit` loads one page in Noibu's own browser and runs the WCAG checks on it; `noibu_list_detected_issues` (`kind: "ADA"`) reads the results back. Nothing to install, and it works whatever browser this session has. Use it for every audit on this host. Antigravity's built-in browser can't run page scripts, so never try to scan with it. A Playwright MCP server (`browser_navigate` + `browser_evaluate`), if the session happens to have one, is only the fallback for when the Noibu audit is refused (no write access to the domain); then use `references/scan-snippet.md` verbatim.
2. **Domain.** You need the domain's UUID, `numId` and `companyId` (all from `noibu_get_domain`; the audit call takes `numId` and `companyId`, the rest take the UUID). UUID only → `noibu_get_domain` still, for those two numbers. Name only → `noibu_get_domain`. Neither → `noibu_list_domains`; use the domain if there's exactly one, otherwise ask. Never block on this.

Repo and ticket tools are only needed if the operator opts into automated PRs/tickets, and only if such tools are already in the session — see Step 4. They are never solicited.

---

## Rules

- **Never expose the scanning tool by name.** No "axe-core" in customer-facing output.
- **Every WCAG criterion links to its W3C Understanding page**: `https://www.w3.org/WAI/WCAG21/Understanding/<slug>.html`, taken from the criterion table in `references/wcag-violations.md` (Noibu audit results).
- **"Pageviews," never "visits."**
- **"GitHub Issue," never bare "Issue."**
- **"Automated tickets"** is the umbrella term for any ticket/issue automation produces. Never "Link" or split by platform in a table.
- **"Severity"** = axe-core's `impact` (critical/serious/moderate/minor). **"Priority"** = the traffic-weighted ranking score (`references/wcag-violations.md`) — determines row order, never shown as a column.
- **Automation naming**: config key `auto_pr`, card label "Auto-draft PR," button copy "Automatically draft a pull request (PR)." Never "Auto-fix."
- **Never merge anything.** A human does all merges, issue-closing, and status changes.
- **Link out, don't embed derived status** — never reproduce a GitHub Issue/ticket's live status in the report.
- **Pool before scoring or reporting anything.** Same rule (the issue's title) on several pages = one finding (`references/wcag-violations.md` → Pooling, Noibu audit results).
- **A "link" means an actual `<a href>`, never styled text.** External URLs: `<a href="...">text</a>`. Same-document (e.g. Key Findings row → detail section): `<a name="finding-N"/>` + `<a href="#finding-N">`.
- **No subagent for the scan.** The Noibu audit calls are quick and their results small; run them directly. (Ignore the next rule's subagent allowance on this host.)
- **A subagent, if this host offers one, may run Step 1's scan only.** The scan is read-only and self-contained, so delegating it to keep this session's context light is fine. The subagent must return the raw pooled findings as data; nothing else may be delegated. **Steps 2–4 always run directly in this session**: the report build, the chat reply, and saving the file. A subagent's prose summary drifts from Step 3's required chat structure.

---

# On-demand flow

## Step 1 — Resolve and scan

1. Confirm the scanner from Setup is available, then resolve the domain.
2. Pull the top pages by 30-day pageviews with exactly this call (tested), with the dates set to the last 30 days:
   ```
   noibu_get_page_visits({
     domainId: "<uuid>",
     input: {
       periodOptions: { dateTimeRange: { startTime: "<30 days ago, ISO>", endTime: "<now, ISO>" } },
       queryInput: {
         measures: [{ aggregate: { measureFunc: "COUNT", target: { field: "PAGE_VISIT_ID" }, measureAlias: "pageviews" } }],
         groupBy: { fieldSegments: ["URL"] },
         orderBy: { measureAlias: "pageviews", direction: "DESCENDING" },
         limit: 15
       }
     },
     skill: "accessibility-audit", skillStep: "top-pages", skillVersion: "antigravity:1.0.0-beta.1"
   })
   ```
   `url` comes back as a path; prefix it with `https://<domain>`. Skip pages that only render with a cart or a login (checkout, account, order pages), since loading them cold redirects and you'd scan a different page. Keep the first 10 that remain.
3. **Run the audits one page at a time.** Noibu runs one audit per domain at a time: a start call made while another audit is running gets that audit back instead of a new one (same run id, the other page's `url`), so starting all 10 together scans only the first page. For each page, in order, one response with two calls:
   - `noibu_start_ada_audit` with `{"domainNumId": <numId>, "companyId": <companyId>, "url": "<absolute page URL>", "skill": "accessibility-audit", "skillStep": "scan", "skillVersion": "antigravity:1.0.0-beta.1"}` (always pass `companyId`: the auto-fill fails);
   - the terminal tool with `sleep 20`, `WaitMsBeforeAsync: 25000` (so the command finishes inside the call and no "waiting" message is needed).

   Check each start's result: a new run id with this page's `url` means it started. A run with **another page's url** means the previous audit is still running: run `sleep 10` the same way and start this page again (at most twice, then skip the page and say so in the report). Keep every run id (it makes the page's console link, `https://console.noibu.com/<domain UUID>/ada-audit/runs?ids=<run id>`) and the first `startedAt`. Write no text while doing this: the calls are the progress. A refused call (no write access) → use the Playwright fallback from Setup if the session has it, otherwise say in one sentence that running audits needs write access to the domain in Noibu, and stop.
4. **Read the results** once the last page's sleep is done: read `references/wcag-violations.md` (and the platform file) and call `noibu_list_detected_issues` with `{"domainId": "<uuid>", "kind": "ADA", "device": "OTHER", "limit": 500}` in the same response. Keep only issues whose `url` is one of the scanned pages and whose `lastSeenAt` is at or after the first `startedAt` (older rows are earlier audits). A scanned page with no rows has 0 violations.
5. Pool every violation (see **Pooling** and **Noibu audit results** in `references/wcag-violations.md`), score with the Priority formula, sort descending.

Steps 2 onward always run directly in this session.

## Step 2 — Generate the report

Build the report from the pooled, ranked findings as a self-contained HTML document. There's no PDF renderer on this host. Plain HTML elements, minimal CSS, no card chrome or dashboard layout, same as the other skills' exports.

**It is a white printed page, whatever theme the viewer uses.** Antigravity opens HTML files in a dark panel, so a page that only sets text colours comes out grey on black. Start the document with exactly this `<head>` and don't set any other page, table or text colours (the severity cards and badges keep their own colours below):

```html
<head><meta charset="utf-8"><meta name="color-scheme" content="light">
<title>[Domain] Accessibility Audit</title>
<style>
:root{color-scheme:light}
html,body{background:#ffffff !important;color:#1f2328 !important}
body{font:15px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Arial,sans-serif;max-width:880px;margin:0 auto;padding:40px 32px}
h1,h2,h3,p,li,td,th,span,div{color:#1f2328}
h1{font-size:28px;margin:0 0 6px}h2{font-size:21px;margin:36px 0 12px;padding-bottom:6px;border-bottom:1px solid #d0d7de}h3{font-size:17px;margin:28px 0 8px}
.muted,.disclaimer{color:#57606a}
a{color:#0b57d0}
table{width:100%;border-collapse:collapse;background:#ffffff}
th,td{border:1px solid #d0d7de;padding:8px 10px;text-align:left;vertical-align:top;background:#ffffff}
th{background:#f6f8fa;font-weight:600}
code,pre{font-family:ui-monospace,Menlo,monospace;font-size:13px;background:#f6f8fa;color:#1f2328}
</style></head>
```

- **File name**: save to the open workspace as `noibu/[Domain] Accessibility Audit [MM] [DD] [YYYY].html` (e.g. `noibu/Example.com Accessibility Audit 09 09 2026.html`).
- Title, subtitle (domain, standard, page count), audit date, one-line spacer, divider rule.
- Disclaimer (verbatim): *"This skill generates automated WCAG 2.1 AA accessibility reports. Automated tools detect 30%–90% of issues on the pages that were scanned. Results are informational only, not legal advice or a compliance certification. Manual testing by a qualified professional is required for complete coverage."*
- **Executive summary** — intro paragraph, stats paragraph, then severity metric cards. No specific finding named here.
  - **Intro** (2–3 sentences): pages scanned and why, total pageviews covered, AA-is-the-legal-standard line, and (if automation already ran this cycle) how many findings were auto-filed as tickets.
  - **Stats paragraph**: raw instance count + pooled/unique fix count, with the pooling relationship spelled out. E.g. *"We found 271 violation instances across the pages. Many repeat the same issue on multiple pages — once pooled, that's 27 unique fixes."* No severity breakdown or rule-type count here.
  - **Metric cards** — one row, four cards (Critical/Serious/Moderate/Minor) as a single four-column `<table>`, each cell bordered and shaded with a large bold number over a small label. Colors: critical `#A32D2D`/`#FCEBEB`, serious `#854F0B`/`#FAEEDA`, moderate `#8A6D0B`/`#FEF6DA`, minor neutral gray. Zero counts still get a card. Equal-width cells, full content width, matching padding and border.
- **Pages scanned** — table: page (hyperlinked to its live URL), 30-day pageviews, violation instances.
- **Key findings** — table: # / Finding (links to detail section) / WCAG (linked) / Severity / Automated tickets (only if at least one exists at generation time).
- One detail section per finding: severity badge inline and left-aligned at the start of the "Pages affected / Pageviews affected" line (e.g. **Severity:** SERIOUS | Pages affected: 10 | Pageviews affected (30-day, est.): 95,120); WCAG Violation line (criterion + link); plain-English description; **See the elements:** a link to the Noibu audit for each affected page (the run link from step 3; the audit lists every element with its selector and HTML), in place of a selector and HTML block, since the audit results here don't carry them; Suggested fix (+ ticket link if one exists); Scanned pages affected (comma-separated, each hyperlinked) as the final line.
  - **Every element in a finding's detail section is its own block with real spacing, never packed tight against its neighbor** — the severity/pages-affected header line, the WCAG line, the description, the See the elements line, the Suggested fix line, the Automated ticket link line (when present), and the Scanned pages affected line. Give each a non-zero `margin-bottom` sized to its font; nothing should render with less than ~6px of breathing room from what's above or below it.
  - The document is left-aligned by default; the only centered elements are the metric cards' number and label.

No appendix, no per-page violation matrix.

**Before delivering the report**, verify a link resolves in each of: a Pages Scanned row, a Key Findings row, a WCAG criterion, a finding's Scanned pages affected line. Also visually check **every** finding's full detail section — not a sample — for overlap between any two adjacent elements (metric cards included). Fix any defect before Step 3 — don't ship and caveat.

## Step 3 — Reply and deliver the report

One response, exactly these pieces in order, nothing else: no closing sentence, no recap, no "let me know if..." after them.

1. **Chat reply**, three short paragraphs:
   - **Scope** — pages scanned and why, total pageviews, AA-standard line. Same content as the report's intro.
   - **Stats** — raw instance count + pooled/unique fix count with the pooling relationship, then severity as a bullet list (always all four, even at zero):
     > We found 271 violation instances across the pages. Many repeat the same issue on multiple pages — once pooled, that's 27 unique fixes:
     > - 24 serious
     > - 2 moderate
     > - 1 minor
     > - 0 critical
   - **Top violation** — name the single highest-priority finding, e.g. *"The highest-priority issue is **[finding name]**, affecting an estimated [pageviews] pageviews across [N] pages"* — close with *"...the rest of the findings and suggested fixes are in the report below."* This is the only finding named in chat; the report's own intro/stats stay aggregate-only.
2. **Point to the report file:** one line with its workspace path, saying it opens in any browser and can be printed to PDF. Nothing written after that line.
3. **In that same response, the Step 4 question** (the `ask_question` tool, never typed as text).

## Step 4 — Offer fix automation

Always offer it, like the Claude version's fix-automation card: `ask_question` "Want me to start fixing the top findings?" with options **Draft pull requests**, **Create tickets** and **Not now** (Skip or "Not now" → one short line, "Okay, the report is saved whenever you need it.", and nothing else).

**Code is reachable** when the open workspace holds the storefront theme or frontend code (check for the files named in `references/platforms/<platform>.md`), or when repo tools (e.g. GitHub) are in the session. **Tickets are reachable** when a ticket tool (Jira, Linear, GitHub Issues and similar) is in the session. Check silently, only after the operator picks.

- Picked an option whose tools are there → go on below.
- Picked **Draft pull requests** with no code reachable → one short reply: to draft PRs, open the storefront's theme or frontend repo as the workspace (or add the GitHub MCP server from Customizations, MCP Store), then ask again. Stop there.
- Picked **Create tickets** with no ticket tool → one short reply: add the team's ticket tool from Customizations, MCP Store (Jira, Linear or GitHub), then ask again. Stop there.

If the operator accepts, apply the fix-selection rule against the report just generated:

> **Fix-selection rule**: for the top 10 fixable pooled findings (by Priority), draft a PR (`references/platforms/<platform>.md`; for the open workspace, follow the pull-request rules in `antigravity-runtime.md`) or open a ticket, whichever was chosen. Not traceable to a file → ticket only, labelled `needs-investigation`, doesn't consume a slot. Never touch checkout code or merchant-managed settings. Never merge anything.

1. Resolve what the chosen path needs, asked once and only once: for PRs, which repo holds the theme (`owner/name`), unless it's the open workspace; for tickets, the team or project. Nothing is persisted — this session only.
2. Run the fix-selection rule. Every ticket and PR description uses the same fields as the report's finding detail section (Step 2): severity/pages affected/pageviews affected header line, WCAG line (linked), plain-English description, the See the elements links, suggested fix (or the `needs-investigation` note), and a **Scanned pages affected** line listing every page the pooled finding appears on — each one an actual hyperlink to its live URL, never bare page names like "Homepage."

   Reply with one line per finding that got something created — the finding name, then an arrow, then the ticket/PR reference **hyperlinked to that ticket or PR's real URL** (the platform tool's create call returns it; if a platform ever doesn't return a URL, use the platform's standard item-URL pattern rather than posting a bare ID like `NOI-12454` or `#172` with no link). Don't reuse the wording of any example above verbatim — it's illustrating the shape, not text to copy. More than 10 fixable findings → append *"N more findings weren't addressed this run — they'll be picked up on the next scan."* The report isn't regenerated.

There is no recurring-schedule flow on this host — don't offer one, and don't explain its absence.
