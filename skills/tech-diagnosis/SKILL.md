---
name: tech-diagnosis
description: "Diagnose technical issues and Core Web Vital performance problems using Noibu data, and recommend a fix. Use when you want to know what's broken across the store, why an error is happening, what's causing errors, the root cause of poor page performance, how to fix a technical issue, why an error rate spiked, or where errors are concentrated."
---
<!-- overlay: antigravity (from vscode) — findings as Markdown; offers via ask_question in the same response as the findings; batched reads; the open workspace is treated as the storefront code when it matches, so code enrichment and fix/PR drafting use local workspace tools; no scheduling surface -->

# Tech Diagnosis

- **Proactive** — no specific issue. Scans for highest-value errors and CWV problems, surfaces a prioritized list.
- **Reactive** — a specific signal is named. Produces a self-contained finding (Summary → Cause → Fix).

---

**Call metadata:** on every `noibu_*` call this skill drives, pass `skill: "tech-diagnosis"`, `skillVersion: "antigravity:1.0.0-beta.1"`, and a short `skillStep` (see the `querying-noibu-data` skill).

## Setup (always runs first)

1. **Noibu MCP** — confirm connected. If not, stop.
2. **Domain** — UUID → use it. Name given → resolve it with `noibu_get_domain` directly (don't list domains first). Nothing → list and ask. Capture **platform** (Shopify, Magento, etc.).
3. **Mode + window** — detect mode (see below). Default window: 30 days.
4. **Task list** — note the mode-appropriate tasks below and track progress against them internally as you go.

**Load in one batch, in your first turn:** `../querying-noibu-data/SKILL.md`, `../querying-noibu-data/references/antigravity-runtime.md`, `references/errors.md`, `references/performance.md`, `references/handoff.md` (so "Share findings" needs no file read later), `assets/findings-card.html` and `assets/impact-card.html` (app only: when the built-in `generative_ui` skill is available), and the tool schemas for `noibu_get_domain`, `noibu_search_errors`, `noibu_get_error`, `noibu_list_performance_opportunities` (not `noibu_get_page_visits`: its schema is ~59 KB, and the exact queries below are all this skill needs). After the domain resolves, read the one platform file. Don't read other reference files unless a step names them.

**Exact calls — copy these shapes.** Pass `Arguments` to `call_mcp_tool` as a JSON object, never as a string. Add the call metadata (`rationale`, `skill`, `skillVersion`, `skillStep`) at the top level of `Arguments`. Don't look for or read schema files beyond the batch above.

- **Resolve the domain:** `noibu_get_domain` with `{"name": "<domain as the user wrote it>"}`.
- **Error search** (`noibu_search_errors`; everything goes inside `issuesSearch`):
  ```json
  {"issuesSearch": {"domainId": "<uuid>", "days": "LAST7_DAYS",
    "issueConditions": {"conditionMatch": "ALL", "conditions": [
      {"fieldName": "STATE", "operator": "IS_ANY_OF", "comparisonValues": ["new", "open", "in-progress"]},
      {"fieldName": "ERR_TYPE", "operator": "IS_NOT_ANY_OF", "comparisonValues": ["http"]}]},
    "pagination": {"limit": 30, "pageDir": "NEXT_PAGE"},
    "sort": [{"field": "OCCURRENCES", "direction": "DESCENDING"}]}}
  ```
  The rows are in `data.issuesSearch.issues`; the cursor is `data.issuesSearch.nextPageCursor`. Next page: the same call with `"searchCursor": <nextPageCursor from the previous response>` added inside `pagination`. Each row has `humanId`, `title`, `errSig`, `lastSeenAt`, `topUrls`, `occurrenceDetails`, `insights` and `issueUrl`. Skip rows whose `errSig` is `script error` (masked cross-origin errors).
- **Error detail** (`noibu_get_error`): `{"domainId": "<uuid>", "humanId": 209, "days": "LAST7_DAYS"}`. `humanId` is the integer from the search row, never the UUID.
- **A performance finding's number** (`noibu_list_detected_issues`): `{"domainId": "<uuid>", "ids": ["<detectedIssueId from noibu_list_performance_opportunities>"]}`, or to list them `{"domainId": "<uuid>", "kind": "CLS", "states": ["NEW", "OPEN", "IN_PROGRESS"]}` (`kind` is `LCP`, `CLS` or `ADA`; there is no INP kind and no `filter` wrapper). The number is the row's `humanId` (e.g. CLS on Collection, mobile → `40`).

**`noibu_get_page_visits` — don't build these from the schema:** Every measure is `{"aggregate": {"measureAlias", "measureFunc", "target": {"field"}}}`; `orderBy` is a single object. Window = the scan window.

- **Where an error happens** (affected sessions by URL, one issue or several related ones):
  ```json
  {"domainId": "<uuid>", "input": {"periodOptions": {"dateTimeRange": {"startTime": "<start>", "endTime": "<end>"}},
   "queryInput": {"joinFilter": {"issues": [{"issueIds": ["<issue uuid>"]}]}, "groupBy": {"fieldSegments": ["URL"]},
    "measures": [{"aggregate": {"measureAlias": "sessions", "measureFunc": "UNIQ", "target": {"field": "SESSION_ID"}}},
                 {"aggregate": {"measureAlias": "visits", "measureFunc": "COUNT", "target": {"field": "PAGE_VISIT_ID"}}}],
    "orderBy": {"measureAlias": "sessions", "direction": "DESCENDING"}, "limit": 5}}}
  ```
  Use these rows only for the **Top pages affected** table. On high-traffic stores this query sees a fraction of the error's sessions, so never use its total as the finding's session count (see the impact card).
- **Speed breakdown for a page group** (one call per performance finding; device × browser rows with the LCP phases). For INP swap the metric fields for `INP`, `INP_INPUT_DELAY`, `INP_PROCESSING_DURATION`, `INP_PRESENTATION_DELAY`; for CLS use `CLS` alone:
  ```json
  {"domainId": "<uuid>", "input": {"periodOptions": {"dateTimeRange": {"startTime": "<start>", "endTime": "<end>"}},
   "queryInput": {"filters": [{"collectionFilter": {"collection": "PAGE_GROUPS", "operator": "CONTAINS", "comparisonValues": ["<page group, e.g. Home>"]}}],
    "groupBy": {"fieldSegments": ["DEVICE_TYPE", "BROWSER"]},
    "measures": [{"aggregate": {"measureAlias": "visits", "measureFunc": "COUNT", "target": {"field": "PAGE_VISIT_ID"}}},
                 {"aggregate": {"measureAlias": "lcp_p75", "measureFunc": "QUANTILE_75", "target": {"field": "LCP"}}},
                 {"aggregate": {"measureAlias": "load_delay_p75", "measureFunc": "QUANTILE_75", "target": {"field": "LCP_RESOURCE_LOAD_DELAY"}}},
                 {"aggregate": {"measureAlias": "load_duration_p75", "measureFunc": "QUANTILE_75", "target": {"field": "LCP_RESOURCE_LOAD_DURATION"}}},
                 {"aggregate": {"measureAlias": "render_delay_p75", "measureFunc": "QUANTILE_75", "target": {"field": "LCP_ELEMENT_RENDER_DELAY"}}}],
    "orderBy": {"measureAlias": "visits", "direction": "DESCENDING"}, "limit": 6}}}
  ```
  Values are in ms. The phase with the largest p75 is "the slowest part of the load". No connector setup on this host (see Connectors below). `$HOME/.tech-diagnosis-config.json` is optional and holds only `platform_overrides` (see Configuration). Share preferences are asked per session.

## Mode detection

- **Proactive** — no specific issue given. Domain name alone is proactive. Examples: "run tech diagnosis", "what's broken", "scan for issues".
- **Share with vendor** — the operator asks to share a specific issue with its vendor. Skip setup and diagnosis → go to "Share with vendor".
- **Ignore issue** — the operator asks to ignore or close a specific issue by id. Skip setup and diagnosis → go to "Ignore issue".
- **Reactive** — specific issue named alongside domain: error name, metric + page, Noibu issue ID, page URL, or structured handoff from another skill.
- **Ambiguous** — ask: "Are you looking for a scan of what's broken across the store, or do you have a specific issue in mind?"

---

## Rules

- **No client-side data joins.** Each Noibu source on its own terms.
- **Don't overstate impact.** "Present in X sessions", not "blocking X users". No revenue projections or revLost figures.
- **Plain language.** Translate Noibu labels; keep identifiers in code style.
- **Suppress citation sections.**
- **First visible output is the result, never narration.** No preambles, filler, or "let me pull X".
- **Never narrate internals.** No tool names, query parameters, API state values, filter logic, or fallback decisions. Retries happen silently. On this host that includes text written alongside tool calls: between the "Scanning…" line and the findings, write no message text at all (see "Work silently" in `antigravity-runtime.md`): no candidate lists, scores, classifications or progress notes.
- **Pause only at designated points.** Proactive: after the findings list. Reactive: after the closing offer. Both pauses are an `ask_question` call made **in the same response as the findings or finding text** (text first, then the call). Never call `ask_question` in a response that doesn't contain the report it refers to; Antigravity would show the question over an empty screen. Plain text for open-ended answers.
- **No extra closing line** when the pause is an `ask_question`: the question is the call to action. No summary or recap after the report.
- **Page criticality is internal only.** Checkout > Cart > PDP > Collection > Home > Other. Never a labeled field.
- **Name third-party services specifically.** Stack trace says Klaviyo, GTM, Shop Pay → use that name.
- **Every issue carries its number, linked:** `[#id](issueUrl)` on every finding, in chat and in shared reports and tickets (see `antigravity-runtime.md`). Replay URLs and other console links only on explicit request. Vendor-facing messages give the number as plain text.

---

# Proactive mode

**First action — before anything else:** send "Scanning [domain] for the top technical errors and performance issues — this may take a moment."

## Tasks
1. Scan errors
2. Scan performance
3. Rank findings and present them
4. Deep-dive *(added when the operator picks a finding)*

## Step P1: Scan for errors

**Before fetching any errors:** read `references/platforms/[platform].md` (fall back to `generic.md`). Extract the merchant code paths, platform paths, and telemetry paths. These are the patterns used to classify frames — do not skip this step.

Two passes in parallel.

**Pass 1 — Fixable errors:**
Use an error search query — **not the pre-ranked priority list** — so you control the candidate pool.

Run the **Error search** call above (last 7 days, most occurrences first, 30 per page, active states, HTTP errors excluded). Skip `script error` rows and network failures (status 0, ERR_NETWORK, "Failed to fetch" with no merchant frame) when you classify. Metadata only — no stack traces in this call.

**Always fetch up to 3 pages.** Process each page before fetching the next — request the next page with `searchCursor` set to the response's `nextPageCursor`. Stop early only if you already have 2 or more fixable candidates. After 3 pages or when no more pages are available, proceed with whatever you found.

For each candidate on each page, apply filters:
1. **Recency** — at least one occurrence in the last 48 hours. If not → skip.
2. **Volume** — more than 10 occurrences in the 7-day window. If not → skip.

For each survivor, fetch the full error detail to get the JavaScript stack trace frames. Fetch all of a page's survivors together in one turn, not one by one. Classify using the paths extracted from the platform file:
- **No frames** → skip.
- **All frames match platform or telemetry paths** → skip.
- **At least one frame matches a merchant path** → keep as fixable candidate.

Before extracting top 2: **deduplicate** — if two candidates share the same primary file and error message/type, keep only the higher-scoring one and note the other ID as a related issue. Second slot goes to the next distinct error.

**Pass 2 — Vendor errors:**
Reuse the pages and error details Pass 1 already fetched; don't run the search again. Apply the 48h recency and >10 volume floor. Fetch details only for survivors Pass 1 didn't load (together in one turn) and classify frames against the platform file. Extract top 2 vendor candidates by score.

**Classification** — use the platform file already loaded above.
- **Fixable** — at least one frame in merchant-owned code paths.
- **Platform** — frames only in core platform infrastructure (Shopify CDN scripts, monorail, checkout, shopifysvc.com); or any HTTP error (4XX/5XX) with no JS stack trace; or any network/connection failure (status 0, ERR_NETWORK, request aborted) with no JS stack trace. Discarded regardless of endpoint. No exceptions.
- **Telemetry** — frames in known analytics/pixel/beacon scripts (see platform file). Discard silently.
- **Vendor** — third-party frames that aren't telemetry, including `*.shopifyapps.com` and Shopify product endpoints with their own support channel (Shop app, Shop Pay).

Discard platform and telemetry. **Classification is mechanical — no judgment calls.**

**Score:** `occurrences (7-day total) × criticality_weight`
Weights: Checkout=5, Cart=4, PDP=3, Collection=2, Home=1, Other=0.5

## Step P2: Scan for performance

Fetch CWV (LCP, INP, CLS) across all page groups. Filter to pages with at least one metric outside the Good band (see `references/performance.md`).

**Score:** `traffic_weight × severity_score` — traffic_weight normalized (highest=1.0); severity: Poor=3pts, Needs Improvement=1pt per metric.

**One finding per page group and metric.** `noibu_list_performance_opportunities` lists mobile and desktop separately; if the same page group and metric appear in both, merge them into one finding: use the worse device's p75 as the value, name both devices in the description (e.g. "Slow on mobile (5.8 s) and desktop (3.9 s)"), and add both traffic volumes in the stats line. Then take the top 2. Capture: page/group, devices, worst metric + p75 value, band, traffic volume.

## Step P3: Rank findings and present them

Rank all findings by score × criticality weight (ties by page criticality).

**Antigravity app (the `generative_ui` skill is available): prefetch, then the findings card.** Before showing anything, fetch the deep-dive data for every finding you'll offer as "Get fix" (fixable and performance findings), in one parallel batch:
- **Errors:** one `noibu_get_error_trends` call with all their `issueIds` (`timePeriod: "ONE_WEEK"`, `currentInterval: "CURRENT"`, `steps: [7]`); one `noibu_get_error_diagnosis` call with all their `issueIds`; the "Where an error happens" query for each (skip any you already ran); and one total-sessions count for the window (`noibu_search_sessions` COUNT `SESSION_ID`).
- **Performance:** the "Speed breakdown" query for each finding's page group (skip any you already ran) and the page group's share of all page visits.

Then, in **one response**, write the findings card (a user-facing artifact) and one impact card per offered finding as parallel file writes. Impact cards follow the Step 3 rules but are **plain files, not artifacts**: write them to the `scratch/` folder inside the artifact directory (`<artifact_path>/scratch/tech-diagnosis-impact-<number>.html`, e.g. `-impact-51879`, `-impact-lcp-9`) with no `ArtifactMetadata` (or `UserFacing: false`). As user-facing artifacts, every card the operator doesn't open would show up as a loose artifact chip at the end of the turn; `<agent-embed>` renders the plain file the same way. Work out each finding's cause and fix in your thinking now. After this, picking a finding needs no tool calls, so the findings card stays on screen for the rest of the turn. See "Findings card" below.

**Elsewhere (IDE, CLI): a Markdown report** that mirrors the finding cards on the Claude host. Use exactly this shape per finding: **no bullet points**, one blank line between findings, a `---` rule between sections.

```
## Issues you can fix

`[ERROR TYPE, uppercase]` · [#209](issueUrl) · Active
**[Plain-English headline: what the shopper experiences, ≤ 10 words]**
[1–2 sentences: what's wrong, where, who's affected. Name the related variant if dedup found one: "A Safari variant ([#251](issueUrl)) has the same cause."]
*Present in [N] sessions (7 days) · last seen [date] · [pages] · [browser/OS]*
```

- **Headline:** write it in plain English from the shopper's point of view ("Checkout crashes when shoppers click Place Order"), never the raw error message.
- **Description adds what the headline doesn't.** Never restate the headline. Say who is hit hardest (device, browser, traffic source, page) and, for performance findings, which part of the load is slowest when the data has it (for LCP, the largest p75 of `LCP_RESOURCE_LOAD_DELAY`, `LCP_RESOURCE_LOAD_DURATION`, `LCP_ELEMENT_RENDER_DELAY`; for INP, of `INP_INPUT_DELAY`, `INP_PROCESSING_DURATION`, `INP_PRESENTATION_DELAY`; add these measures to the performance query you already run, not a new one).
- **Noibu's own issue title** (e.g. `Cannot read properties of undefined (reading session)`) is not the headline. Put it in code style inside the description sentence only when it helps a developer recognise it; the linked `#id` is what ties the finding back to the console.
- **Related issues** found during deduplication are always named with their linked numbers, as in the template.
- **Performance findings** use the same shape with the metric as the label and the number unlinked: `` `LCP` · #1 · Active ``, then the headline, the description, and an italic line `*p75 3.0 s — Poor · 61,542 page visits · Product · Mobile*` (thresholds in `references/performance.md`).
- **Vendor findings** use `` `[VENDOR NAME] · [ERROR TYPE]` · [#id](issueUrl) · Active `` as the label line, then the same three lines.

Sections, in order: **Issues you can fix** (up to 2; if none: "No active errors found that you can fix directly."), **Performance** (up to 2; if none: "No significant performance issues found."), **Vendor issues** (up to 2, only if any exist; omit the section otherwise, since "no vendor issues" is a coverage statement, not a finding). Nothing else between or after the sections: no coverage notes like "no INP issue surfaced".

### Findings card (Antigravity app)

The card mirrors the Claude plugin's `tech_findings` widget: sections stacked full width (Issues you can fix, Performance, Vendor issues), each finding a card with a header strip (type · number · status badge), title, description and stats; performance cards carry the benchmark bar with threshold labels; vendor findings are collapsed behind "Show details". The Claude card's buttons become the `ask_question` options below.

1. Copy `assets/findings-card.html` unchanged except its `DATA` block. Fill `DATA` from the findings, following the same content rules as the Markdown shape above:
   - `period`: the scan window, e.g. `"Last 7 days"`.
   - `fixable` (up to 2): `type` (e.g. `"JS error"`), `id`, `url` (the tool's `issueUrl`), `status` (`Active`, `Re-emerging` or `Improving`), `title` (the plain-English headline), `desc` (1–2 sentences), `stats` (`"[N] sessions · last seen [date] · [pages] · [browser/OS]"`).
   - `performance` (up to 2): `metric` (`LCP`, `INP` or `CLS`), `id` = the detected issue's short number from `noibu_list_detected_issues` (e.g. `1`), never the `detectedIssueId` UUID; use `null` if there's no detected issue (no url: performance findings are never linked), `status`, `value` as a number in the metric's unit (seconds for LCP, ms for INP, unitless for CLS), `title`, `desc`, `stats` (`"[N] page visits · [page group] · [device]"`).
   - `vendor` (up to 2, or `[]`): `vendor`, `type`, `id`, `url`, `status`, `title`, `desc`, `stats`.
   - Empty arrays show the Claude empty-state lines automatically ("No active errors found that you can fix directly.", "No significant performance issues found.", "No third-party app errors detected.").
2. Save it with the built-in `generative_ui` skill's workflow (artifact `tech-diagnosis-<domain>.html`, user-facing). Don't restyle or resize it; it's sized to fit inline.
3. **Then, in one response:** write one sentence naming the most urgent finding with its linked number, then the embed line `<agent-embed src="file:///<artifact_path>/tech-diagnosis-<domain>.html"></agent-embed>`, and in that **same response** call `ask_question` (single choice):
   - Question: "What would you like to do next?"
   - Up to 4 options mirroring the Claude card buttons, with real numbers, highest-ranked first: `Get fix #209 (checkout crash on Place Order)` for fixable issues, `Get fix: [page group] [metric]` for performance findings, `Share #259 with [vendor]` for vendor findings.
   - Antigravity adds "Other" automatically, so the operator can still type "ignore #209".
   - Never call `ask_question` before the response with the embed line.

**Markdown (no `generative_ui`):** after the three sections, end with one line: "Ask me to fix or share any of these — for example 'fix #209', 'share #36 with the vendor', or 'ignore #209'." Leave out the share example if there are no vendor findings.

**After the pick:** answer with **no tool calls**; everything was prefetched.
1. **The deep-dive response:** the whole finding (Steps 3–4: `##` title, Summary, the prefetched impact card's embed line, Top pages table, Cause) **and, in the same response, the Step 5 `ask_question` tool call** ("What would you like to do next?" with Show me the fix / Share findings and the others that apply). Writing "What would you like to do next?" as text is not enough: make the call. Never end the turn after the deep-dive. Don't repeat the findings card; it's still on screen above.
2. **Each later pick** gets a text-only answer that ends with `ask_question` again (see Step 5), until the operator picks Done or skips.

If a pick does need a tool call (a finding you didn't prefetch, reading code in the workspace, writing a share file), the cards above will fold when the turn ends. Re-add them **only in the turn's final response** (the one with no question): end it with `---`, the line `All findings from this scan:` and the findings card's embed line. Never re-add cards in a response that asks a question; while the turn is still going they're on screen.

In Markdown mode, start the deep-dive with a one-line recap of all findings with their numbers, then `---`.

If the operator asks to put this scan on a recurring cadence: Antigravity can run this on a schedule with its built-in scheduled automations (Antigravity app only). If they want that, set it up with the built-in `automation` skill (see "Scheduling" in `antigravity-runtime.md`), using a prompt that reruns `/tech-diagnosis` for this domain; on other Antigravity surfaces, suggest rerunning `/tech-diagnosis` when they want a fresh scan. Nothing here creates, schedules, or persists a recurring run.

---

## Fix (triggered)

Triggered by the operator asking to fix or dig into a specific issue (e.g. "fix #445", "get the fix for the LCP issue on checkout").

Add a "Deep-dive" task. Enter Reactive mode from Step 2 (domain, platform, window already resolved).

---

## Share with vendor (triggered)

Triggered by the operator asking to share a specific issue with its vendor (e.g. "share #445 with the vendor").

Fetch error detail. Generate a copyable vendor-facing summary (what, which pages, occurrence count, browser/OS breakdown).

Present the summary as copyable text, then ask in one line: "Want me to send this via email or Slack?" — but only if those connectors are already active in the session. If neither is connected, output the summary only. No preferences are saved.

---

## Ignore issue (triggered)

Triggered by the operator asking to ignore or close a specific issue by id (e.g. "ignore issue #445").

Extract issue ID. Call `noibu_update_issue` to close/ignore. Confirm: "Issue #[id] marked as ignored." No further output.

---

# Reactive mode

## Connectors (never solicited)

**Never ask the operator to connect anything, and never name a connector that isn't there**: no "this would be more accurate if", and no explaining why something is missing. Go straight from the signal to the data.

Check silently what's available and use it:
- **The open workspace.** If it contains the storefront code (theme files, frontend source, or the scripts named in stack frames), it's the code source for enrichment and fixes. Check with a quick workspace search for a file or selector from the stack trace before deciding it isn't there.
- **Other session tools** (GitHub, Shopify, Jira, Linear, Slack, …): use them if they're present. If a tool is absent, carry on without it and say nothing.

## Tasks
- Understanding the issue
- Measure the impact
- Trace the cause
- Recommend a fix
- Optional handoff *(conditional)*

## Step 1: Identify the signal

Translate the prompt to symptom, scope, and context. If clear, fetch immediately — don't narrate it back. If ambiguous, ask one clarifying question.

| Prompt | Signal |
|---|---|
| "Why is LCP poor on checkout?" | Performance — LCP — checkout |
| "What's causing errors on Safari mobile?" | Errors — Safari mobile |

## Step 2: Fetch focused data

Targeted queries only — no broad surveys. Run in parallel where possible.
- **Errors** — priority issues matching scope; full detail for top 1–2. If this issue had related issues noted during proactive deduplication, fetch those too. Surface in the fix: "This fix should also resolve issue #[id] — same root cause, different trigger path."
- **Performance** — CWV at p75 for affected URLs/page group, by device and browser.
- **Combined** — both, scoped to the relevant page/segment.

## Step 3: Render Summary

Mirrors the Claude plugin's reactive summary. For the finding:
1. Finding title as a `##` heading, ending with its issue number: `## [Title] ([#id](issueUrl))` for errors, `## [Title] (#id)` unlinked for performance findings.
2. `### Summary`, then a 2–3 sentence narrative: impact only — who's affected, how many, what they experience, trend. No error codes or endpoint names.
3. **Impacted-sessions card** (Antigravity app; elsewhere give the same figures in one sentence). Copy `assets/impact-card.html` unchanged except its `DATA` block and save it as a plain file at `<artifact_path>/scratch/tech-diagnosis-impact-<id>.html` (not a user-facing artifact; in the proactive flow it was already written during the prefetch):
   - Errors: `sessions` = the sum of the daily `leads` in `series` below (the same source as the chart and the Noibu console; on a busy store the page-visit query can show a small fraction of what the trend shows), `share` = that ÷ total sessions in the window (total from `noibu_search_sessions` with the COUNT `SESSION_ID` example in its description), `series` = one point per day from `noibu_get_error_trends` (`timePeriod: "ONE_WEEK"`, `currentInterval: "CURRENT"`, `steps: [7]`, `issueIds: [...]`) using each day's `leads`, labelled like `"Nov 20"`; drop days after the window. `chartLabel: "Affected shoppers per day"`.
   - Performance: `sessions` = page visits of the page group in the window (label it in `sessionsSub`, e.g. `"page visits · last 7 days"`), `share` = that ÷ all page visits, `series: []` (the chart hides itself).
4. `**Top pages affected:**` a 3–5 row table built from the exact queries above. Errors: `URL · Share of affected sessions`, each row's sessions ÷ the rows' total, as a percentage (e.g. `/cart · 96%`); no raw counts, since they don't add up to the card's total. Performance: `Device · Browser · Visits · p75 [metric] · Slowest part` (the largest phase). **Never include a column whose value is the same on every row** (e.g. a URL column when every row is `/`); say it once in the sentence above the table instead.

Post-processing: see `references/errors.md` (errors) and `references/performance.md` (performance). Rank by severity → page criticality → sessions. Cap at 3–5 findings.

## Step 4: Trace the cause

- **Noibu AI diagnosis** — use Why/Impact as the basis for the cause narrative.
- **Code enrichment.** First try the open workspace: search for the file, function or selector from the stack frame or Noibu data and read about 20 lines of context around it. Use repo tools (e.g. GitHub) if they're in the session and the workspace doesn't hold the code. If neither works, skip silently and don't mention it.
- **Platform enrichment** — only if store tools (e.g. Shopify) are in the session: query store data to confirm or refute the hypothesis. Absent → skip silently, do not mention it.
- **Live page inspection.** Don't assume browser automation. Use the built-in URL-reading tool on `https://{domain}{path}` (construct from resolved domain + Noibu paths, no need to ask) → pattern-based only, if `web_fetch` is unavailable or a fetch call fails. After fetching, extract only `<script>` `src` and `crossorigin` — discard full HTML immediately. For INP without page inspection, fetch clicked selectors from Noibu.

If any enrichment source errors, skip it immediately and continue — treat as unavailable, no retries.

See `references/errors.md` and `references/performance.md` for guidance.

**Render cause:** open with "From here on, I'm reasoning over the data rather than reporting it…". Commit to the primary cause; note alternatives in one sentence.

## Step 5: Closing offer

Determine the fix internally but **do not render it yet**. Commit to the most likely fix; note alternatives in one sentence. Write the whole finding (title, Summary narrative, impact-card embed line, Top pages table, Cause) as the message text of one response, and in that **same response** call `ask_question` with these options, mirroring the Claude `next_steps` panel (without the tool, list them as plain text):

> What would you like to do next?
> - **Automatically draft a pull request (PR) — [low|medium|high] risk** — offer this **only** when the code is in the open workspace or repo tools are in the session, **and** a specific file and line was identified. If either is untrue, omit the line entirely: no disabled variant, no explanation of why it isn't there.
> - **Show me the fix**
> - **Open a ticket** — offer this only when a ticket tool (Jira, Linear, GitHub Issues, Notion, …) is in the session. None present → omit the line, say nothing about it.
> - **Share findings**

Nothing renders after this prompt except the operator's reply.

**After a pick here:**
- **Show me the fix** (with no workspace code to read): answer as a text-only response from what you prefetched and end it with `ask_question` again: the options not yet used, plus **Done** when only one is left (the tool needs 2 to 4 options). Repeat until the operator picks Done or skips.
- **Share findings, Open a ticket, Draft a PR, or a fix that needs reading or editing workspace code:** don't start it in this turn (any tool call here folds the report above). Reply with one text-only line ending in a question, then stop:
  - Share: "Reply **share** and I'll write these findings up as a document [in your workspace / in this conversation], or tell me where else they should go[, like email or Slack: only channels whose tools are in this session]." Use exactly this line; don't add "would you like me to…" after it.
  - Ticket: "Reply **ticket** and I'll open one in [tool] for #[id]. Which project should it go in?"
  - PR or code fix: "Reply **fix it** and I'll make the change in [file] for you to review. Want a pull request too?"
  When they reply, do it in that new turn (see `references/handoff.md`); the report above stays where it is.

**Done or skip:** the final response is one short line, "Okay, I'll leave it here." Never send an empty response: Antigravity rejects it, and the error step folds everything above it away. If an answer in this turn did need a tool call (something typed under Other), add `---`, `All findings from this scan:` and the findings card's embed line after that short line.

**When "Show me the fix" is chosen:** show the fix only, without repeating the Summary or Cause. If the file is in the open workspace, show it as the concrete edit to that file (path + diff) and ask whether to apply it. Don't edit until they say yes. Then **always** end with the closing offer again as `ask_question`: the remaining "What would you like to do next?" options (minus "Show me the fix"), plus **Done** if only one is left. Don't replace it with a free-form sentence.

**When "Draft a PR" is chosen:** follow the pull-request rules in `antigravity-runtime.md`. Create a branch, make the edit, and open the PR only with tools or terminal commands the user approves. Never merge or deploy.

### Output structure

```
## [Finding title] ([#id](issueUrl))

### Summary
[2–3 sentences — impact only. No error codes or endpoint names.]
<agent-embed src="file:///<artifact_path>/scratch/tech-diagnosis-impact-<id>.html"></agent-embed>   (impacted-sessions card)
**Top pages affected:** 3–5 row table (no constant columns)

### What's likely causing it
*From here on, I'm reasoning over the data rather than reporting it...*
[1–2 sentences — hypothesis only. Start from why.]

[Closing offer: the `ask_question` call in this same response. No closing sentence: the question is the call to action. Only without `ask_question`, end with: "Ask me to [draft a PR with the fix, ]show the fix, open a ticket, or share findings — or choose another issue to dig into." (bracketed clause only if the PR option was offered)]

--- after "Show me the fix" ---

### How to fix it
[Specific change only. Code or config, testing note, alternative pointer.]

### Technical details  [on request or via the share flow]
```

## Step 6: Handoff *(conditional)*

See `references/handoff.md` for the full ticket and report flow.

---

## Configuration

`$HOME/.tech-diagnosis-config.json` is optional and holds one key:

```json
{
  "platform_overrides": {
    "merchant_paths": ["..."],
    "vendor_paths": ["..."]
  }
}
```

Read during stack-frame classification (`references/errors.md`); absent means fall back to the built-in platform reference file. No connector state is stored or remembered. Ticket and share preferences are asked per session.
