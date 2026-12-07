---
name: segment-analysis
description: "Analyze segment and traffic performance using Noibu data. Use when you want to know which channels, devices, or countries convert best, how mobile compares to desktop, where your traffic is coming from, which segments are underperforming, or where to find your best and worst converting customer segments."
---
<!-- overlay: replace — triage board rendered with generative_ui embeds in the Antigravity app, markdown report elsewhere; offers become conversational — upstream @ df2f03fcd2c7 -->

# Noibu Segment Conversion Analysis

Surfaces which segments are winning or losing, and why — as a triage board (Antigravity app) or markdown report
built from Noibu session data.

**Call metadata:** on every `noibu_*` call this skill drives, pass `skill: "segment-analysis"`, `skillVersion: "antigravity:1.0.0-beta.2"`, and a short `skillStep` (see the `querying-noibu-data` skill).

## How it works

- **Quick answer** (focused question) → run 1–2 queries, answer directly, offer to go deeper.
- **Full analysis** (broad request, bare invocation, or "yes" to the offer) → the workflow below.

## Setup — before any query

**Work quietly.** The first thing the user sees is the board (or, outside the Antigravity app, the report) — no "let me…" commentary before it (see "Work silently" in `antigravity-runtime.md`).

- **Resolve the domain first.** Use what the user gave (name or UUID). If nothing, ask conversationally which one, listing their domains — don't ask about anything else. If exactly one domain, skip the question.
- **Confirm every field name by role** before using it. Reference files name fields by role, never hard-coded column names.
- **In the Antigravity app** (the `generative_ui` skill is available), read `assets/overview-card.html` and `assets/priorities-card.html` in the same batch as `references/queries.md`: the full analysis ends in the triage board ("Rendering the board").
- **Default window:** last 30 days unless the user specifies otherwise.
- **Analyze what's present, never flag what's missing.** If a measure comes back empty (e.g. revenue per session), leave it out: no column of dashes, finding, card note, caveat or export line about it. The Direct / Unknown share is the one exception (the card's banner).
- **If the dataset is near-zero** (total sessions 0 or a handful), say plainly that the domain has no traffic in this window and offer to widen the range.

---

## Quick answer

For focused questions ("which channel converts best?", "how does mobile compare to desktop?", "which countries are underperforming?"):

1. Run only the 1–2 queries needed and answer directly.
2. Ask conversationally whether they'd like the full analysis: "Want me to run a full segment analysis — survey device, country, and channel, then dig into anomalies? Reply yes or no."

Don't run the full workflow or render the report for a quick answer.

---

## Full analysis

**Loading reference files:** Use the `Read` tool. All files live in a `references/` subdirectory next to this SKILL.md — derive the base path from wherever this file was loaded from.

1. Read `references/queries.md` now, before running any queries.
2. Run the workflow from queries.md, including the Step 3 follow-up for each of the top 3 signals: every query runs before anything is shown. In the Antigravity app, skip the Step 2 transition line and run the follow-ups straight away.
3. Render: in the Antigravity app, the triage board ("Rendering the board" below); elsewhere, the Markdown report ("Rendering the report").

---

## Follow-up questions after a report

A user question naming a specific segment signal from a report already in this conversation ("why is Canada converting so low?", "dig into the campaign drag") — handle as a focused follow-up, not a re-run of the full analysis.

- Reuse evidence already gathered; only re-query if genuinely new depth is needed.
- Diagnose root cause first, then route the action:
  - UX / campaign / localization / tracking gap → one concrete owner-routed action + the check that confirms resolution.
  - Priority error or CWV → invoke the `tech-diagnosis` skill inline if it's available; otherwise handle the cause inline — don't mention or recommend installing another skill.
- **Respond in plain chat text.** Format: root cause in 1–2 sentences · evidence table (≤8 rows) · recommended action.

---

## Rendering the board (Antigravity app)

Mirrors the Claude plugin's segment triage board: an **Overview** card, then exactly 3 **Priority** cards ranked by sessions affected. The board is for deciding in about 15 seconds what to dig into, so each Priority card states the signal only; the *why* and *what next* come when the user picks it. Every query, including each priority's Step 3 follow-up, has already run before the board is shown, so answering a pick needs no tool calls and the board stays on screen.

**Channel names:** show a readable name everywhere on the board and in answers, with the raw `source / medium` kept as `raw` (the card's tooltip). `facebook / cpc` → "Facebook Ads" · `google / cpc` → "Google Ads" · `google / product_sync` → "Google Shopping" · `ig / social` → "Instagram" · `sendlane / email` → "Sendlane Email" · `chatgpt.com / –` → "ChatGPT" · `(none) / (none)` → "Direct / Unknown". With no obvious mapping, capitalize the source and add the medium (`steam / referral` → "Steam Referral").

1. **Write both cards in one response** (parallel file writes, user-facing artifacts, `generative_ui` workflow): copy `assets/overview-card.html` to `segment-overview-<domain>.html` and `assets/priorities-card.html` to `segment-priorities-<domain>.html`, replacing only each `DATA` block.
   - **Overview:** `context` = `[total sessions] · [site CVR%] conversion rate`. `conversion` = Site wide, Mobile, Desktop in that order (CVR as a display string, sessions as a number). `countries` = top 5 by sessions with a flag emoji, leaving out bot-disqualified ones (Step 1.5). `bestChannels` = top 5 by CVR among channels with at least 1% of sessions, never Direct / Unknown. `topChannels` = top 5 by sessions; Direct / Unknown stays in this list with `direct: true` (the collapsed view skips it). Every row has `sessions` and `cvr`, plus `rps` (revenue per session) when it is populated; leave `rps` out when it isn't (the column then disappears). `untrackedPct` = Direct / Unknown's share of sessions in % (the card shows a banner at 5% or more).
   - **Priorities:** the top 3 signals from Step 2, ranked by sessions affected; show exactly 3 and leave `more` at 0. `label` = the signal type, one of `LOW MOBILE CONVERSION` · `HIGH-TRAFFIC UNDERPERFORMER` · `CAMPAIGN DRAG` · `LOCALIZATION GAP` · `HIGH-VALUE CHANNEL` · `DEVICE GAP`. `title` = the segment name (readable channel name, country, or device). `finding` = one sentence: the key number against its benchmark and why it matters, no cause or action. `sessions` = the segment's sessions in the window. `note` = the Step 1.5 footnote for an excluded segment above 1% of sessions ("China (19,984 sessions, 0% CVR) excluded — likely bot or non-addressable traffic."), else "". With no signals, `priorities: []` and `empty` = the "No signals this run" line.
   - **Small numbers:** when a signal rests on very few orders, say so in its `finding` rather than leaving a big rate to stand alone.
2. **One response:** one sentence naming the top priority and its number, then the two embeds (overview first), and in that same response a call to the `ask_question` **tool** (question "What would you like to do next?"; never type the question as text instead, since only the tool gives the user options to click) with "Investigate: [segment]" for each priority (up to 3) and **Download report**.
3. **After a pick:**
   - **Investigate** → a text-only answer in plain words (readable channel names, campaign names as plain text, never code-formatted values like `google / cpc`) from the Step 3 evidence already gathered, following "Follow-up questions after a report" above (root cause, the evidence in ≤8 rows, the action routed by cause), with no new queries and no repeated cards. End the answer with the action (no "reply" line, no question in the text), then **in the same response, always** call `ask_question` again: the priorities not yet investigated, **Dig deeper: [the specific data, a few words]** when more Noibu data would help, and **Download report** (add **Done** when only one option is left).
   - **Dig deeper** → one text-only line, "Reply **dig deeper** and I'll pull [the specific data].", and nothing else (a new message starts the queries, so the board stays put). In that new message, run the queries, answer, and re-add no cards.
   - **Download report** → the export line from "Closing offer" below (a new message starts the export).
   - **Done / Skip** → "Okay, I'll leave it here."

## Rendering the report

Outside the Antigravity app (no `generative_ui`), and for the exported document.

**Guiding principle: insights first, data second.** The report must be scannable in 30 seconds. Every table that follows is supporting evidence, not the headline.

**Structure:**

### Section 1 — Key findings & recommended actions

Write this section after both phases are complete — it should synthesize everything, including deeper analysis discoveries. Lead with up to 3 numbered finding + action pairs, ordered by impact. Every finding must name a specific segment and a concrete number. Every action must be specific enough to hand off. No tables in this section.

### Section 2 — Segment overview

One table per dimension, each with a specific insight callout:

- **Devices** — table: Device | Sessions | Conversion rate | Revenue/session.
- **Countries** (top segments) — table: Country | Sessions | Conversion rate | Revenue/session.
- **Channels** (UTM source/medium) — table: Channel | Sessions | Conversion rate | Revenue/session.

### Section 3 — Evidence from deeper analysis

This section exists to show why the actions in Section 1 are warranted — not to restate them. Each entry is the evidence trail for a finding already summarized above. Do not repeat the finding or the action here. Cap tables at 8 rows.

### No signals this run

If nothing stands out above the site-wide benchmark and the bot-filter gate (see `references/queries.md`, Step 1.5), say so plainly instead of padding with weak signals.

---

### Closing offer (always, after a full report)

On the board, the offer is the `ask_question` call in "Rendering the board"; the line below is for the Markdown report. The Claude host shows an action bar under the report with an Export button; this host doesn't, so end every full report with the offer instead: call `ask_question` in the same response as the report text (see "Offers after a report" in `antigravity-runtime.md`), otherwise one plain-text line:

> What next? **Dig into one of these findings** · **Export this report** (saved as an HTML file in your workspace) · **Done for now**

Nothing after the offer. "Export" doesn't start the export in this turn (writing the file would fold the report above): reply with one text-only line, "Reply **export** and I'll save this report as an HTML file in your workspace.", and when they reply, follow "Exporting the report" below in that new turn; a finding routes to "Follow-up questions after a report".

## Exporting the report

Triggered by the user asking to export, download, or save the report as a document.

Export-only — do not call any Noibu tools and do not re-query. Reuse the data already in this conversation. Read `references/export-pdf.md` and follow the instructions there.

## Recurring reports

If the user asks to put this on a schedule: Antigravity can run this on a schedule with its built-in scheduled automations (Antigravity app only). If they want that, set it up with the built-in `automation` skill (see "Scheduling" in `antigravity-runtime.md`), using a prompt that reruns `/segment-analysis` for this domain; on other Antigravity surfaces, suggest rerunning `/segment-analysis` when they want a fresh read. Nothing here creates, schedules, or persists a recurring run.

---

## Data quality notes

- **Currency anomalies**: Very high revenue per session for a single country
  usually means local currency, not USD. Flag it rather than presenting it
  at face value.
- **Untagged traffic**: A large share of sessions with no channel attribution
  is a tracking gap worth noting explicitly.
- **Awareness campaigns at zero conversion**: Expected — but still worth
  calling out so the user can confirm the campaign objective is non-conversion.
- **Express checkout on mobile**: More completed purchases than payment page
  views is normal — Apple Pay and Shop Pay bypass the payment step. Explain
  it rather than treating it as a data error.

The board (or report) as rendered in the conversation is the deliverable — conclude here.
