---
name: store-pulse
description: An instant, at-a-glance read on your store's health — run on demand. Use to check on how the overall store is doing.
---
<!-- overlay: antigravity — card via generative_ui in the Antigravity app, Markdown elsewhere; scheduling via /automation — derived from the VS Code overlay (upstream @ eb6518bc30fd) -->

# Store Pulse

A stateless health check. Every run resolves the domain, pulls fresh Core KPIs + Purchase Funnel data (plus any optional blocks requested), and shows them as a Store Pulse card in the Antigravity app, or as a Markdown report elsewhere. Nothing persists between runs. Re-run any time for a fresh read.

**Call metadata:** on every `noibu_*` call this skill drives, pass `skill: "store-pulse"`, `skillVersion: "antigravity:1.0.0-beta.2"`, and a short `skillStep` (see the `querying-noibu-data` skill).

## Flow

### 0. Load everything in one batch

In a single turn, read all of these together, then don't read anything else unless a step below says so:
`../querying-noibu-data/SKILL.md`, `../querying-noibu-data/references/antigravity-runtime.md`, `references/blocks/core-kpis.md`, `references/blocks/purchase-funnel.md`, `references/inline-snapshot.md`, `assets/card.html` (app only), and the tool schemas for `noibu_get_domain`, `noibu_search_sessions` and `noibu_get_session_trends`.

**Tools for this skill:** `noibu_get_domain` / `noibu_list_domains`, `noibu_search_sessions`, `noibu_get_session_trends` (only for the gap check in step 4), plus whatever an optional block's reference file names. Don't call error, issue, release or performance tools here. The follow-up threads are answered from session data prefetched before the card is shown (see "Where to next" in `references/inline-snapshot.md`); anything deeper goes to the right skill afterwards.

### 1. Resolve the domain

- **User gave a UUID** → use it directly.
- **User named a domain** → resolve it with `noibu_get_domain` (try the `www.` variant if the bare name misses). If it still doesn't match, call `noibu_list_domains`, tell them the named domain isn't in their Noibu account, list what is, and stop. Never silently substitute a different domain.
- **User didn't name a domain** → call `noibu_list_domains`.
- **User didn't name a domain** → one result, use it. Multiple results → ask (the `ask_question` tool, otherwise plain text), e.g. "Which store should I check — [name 1], [name 2], or [name 3]?" and wait for their reply. Don't guess.

### 2. Pick the window

Default to the **last 24h vs. the prior 24h**. If the user asks for a different window ("this week", "last 30 days"), use that instead — same query shape, different `dateTimeRange`. State the window used in the report header.

### 3. Choose blocks

`core-kpis` and `purchase-funnel` are always included. Only if the user asked about products, channels or paid traffic, add the matching block(s). Otherwise don't ask; run the two default blocks. (Asking up front slows every run, and the card's follow-up question already offers deeper threads.)

Read `references/blocks/<id>.md` for each block picked (default and optional) before querying — those files define the exact metrics, MCP query shapes, methodology tooltips, empty-state handling, and polarity. Don't rewrite or second-guess them; reuse the query shapes and table columns verbatim.

### 4. Fetch the data

Run the MCP queries from each included block's reference file for both the current and prior windows. Compute deltas vs. the prior period of equal length. Issue all the block queries together in one turn. Then pick the three follow-up threads and prefetch their data in one more parallel batch, before writing the card (see "Where to next" in `references/inline-snapshot.md`).

**Tracking-gap check.** If sessions fell more than 40% vs. the prior window, make one `noibu_get_session_trends` call (HOUR resolution, both windows) before writing anything. If there's a run of 3+ consecutive hours at or near zero sessions after normal traffic, the headline is not a traffic drop: say Noibu stopped receiving sessions from [time, in the user's local time] and that this usually means the Noibu script stopped loading or the site was down, then give the KPIs with that caveat. Put "Why did Noibu stop receiving sessions?" first in the follow-up options. Use the trend data you already have; don't investigate further in this skill.

### 5. Report

In the Antigravity app, show the Store Pulse card (see `references/inline-snapshot.md`). Elsewhere, print this Markdown report:

```markdown
# Store Pulse — [domain] ([period label])

[1-2 sentence editorial summary — lead with the most notable thing, mix wins and concerns, use specific numbers]

## Core KPIs

| Metric | Value | vs prior |
|---|---|---|
| Sessions | ... | ... |
| Engagement | ... | ... |
| Conversion | ... | ... |
| AOV | ... | ... |
| RPS | ... | ... |

## Purchase funnel

| Step | % of sessions | Sessions | Δ pp |
|---|---|---|---|
| Enter store | 100% | ... | ... |
| View product | ... | ... | ... |
| Add to cart | ... | ... | ... |
| Start checkout | ... | ... | ... |
| Checkout complete | ... | ... | ... |

[+ one section per optional block picked, using that block's table shape from its reference file — Top products, Channel performance, Paid ad performance]
```

Use each block's own empty-state and polarity rules (e.g., "No traffic in this window") rather than blank cells or guessed numbers.

See `references/inline-snapshot.md` for the full response-shape contract — the exact order of the editorial summary, this report, and the investigate-thread follow-up below.

### 6. Recurring checks

Don't offer one unprompted. If the user asks for a recurring check, see "Scheduling" in the runtime file: in the Antigravity app, set it up with the built-in `automation` skill, using "Run /store-pulse for [domain] and show the Store Pulse card. This is a scheduled run: nobody is there to answer, so don't ask any questions." as the task; elsewhere, suggest rerunning `/store-pulse`.

### 7. Offer a next thread to pull on

In the same response as the summary and card, call `ask_question` with the follow-up threads — see `references/inline-snapshot.md`'s "How to send it" and "Where to next".

## File map

```
store-pulse/
├── SKILL.md
├── assets/card.html          # Store Pulse card template (generative_ui)
├── references/blocks/{core-kpis,purchase-funnel,top-products,channel-performance,paid-performance}.md
└── references/inline-snapshot.md
```

Read `references/blocks/<id>.md` for block specs (metrics, MCP query shapes, methodology tooltips, empty states, polarity). Read `references/inline-snapshot.md` for the full response-shape contract.
