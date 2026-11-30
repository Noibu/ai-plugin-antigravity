<!-- overlay: antigravity — card via the built-in generative_ui skill (Antigravity app), Markdown tables elsewhere; next steps via ask_question in the same response as the summary and card — derived from the Claude plugin's inline snapshot -->

# Inline snapshot (response shape)

Store Pulse's response, rendered every run, stateless. Run the `core-kpis` and
`purchase-funnel` queries yourself (plus any optional blocks picked), following
`references/blocks/<id>.md` for each, then render. The card is a snapshot: numbers are
baked in, and it never re-fetches.

## Response shape

Order matters: the user must see the summary and the numbers before the follow-up
question. Antigravity shows message text you write in the same response as a tool call,
but nothing you write after the turn's last tool call until the turn ends.

1. **Editorial summary.** 2–3 sentences of plain prose, no bullets, no headers. Lead
   with the most notable thing (a drop, a surprise, a trend, or a tracking gap from the
   gap check). Mix wins and concerns. Use specific numbers.
2. **The numbers:**
   - **Antigravity app (the `generative_ui` skill is available):** the Store Pulse card
     embed. See "Card" below. Nothing else inside the card: no summary, no headers.
   - **Otherwise:** the Markdown report from SKILL.md's "Report" step.
   - **Optional blocks** (Top products, Channel performance, Paid ad performance) are
     always Markdown tables under the card, using each block's table shape.
3. **Where to next.** See below.

**How to send it:** write steps 1 and 2 as the message text of one response, and in that
**same response** call `ask_question` for step 3 (text first, then the call). Never call
`ask_question` in a response that doesn't already contain the summary and the card or
report. If `ask_question` isn't available, end the text with the numbered list instead.

## Card

1. Read `../assets/card.html`. Copy it unchanged except the `DATA` block between
   `// ===== DATA` and `// ===== end DATA =====`.
2. Fill `DATA`:
   - `domain`: the resolved domain name. `period`: e.g. `"Last 24h vs prior 24h"`, or
     the window the user asked for. `note`: `""`, or "No traffic in this window." when
     sessions are zero.
   - `kpis`: keep the five entries in order (Sessions, Engagement, Conversion, AOV,
     RPS) and keep their `unit` and `tip`. `value` is the formatted display string
     (`"14,339"`, `"55.2%"`, `"0.31%"`, `"$81.79"`, `"$0.25"`; `"—"` when empty, per
     `core-kpis.md`). `delta` is a number or `null`: relative % change for Sessions,
     AOV and RPS; percentage-point change for Engagement and Conversion.
   - `funnel`: raw session counts per step (not percentages), the five steps in order.
     `delta` on step 1 is the % change in sessions; on steps 2–5 the pp change in reach
     (% of step 1), as in `purchase-funnel.md`.
     A step Noibu doesn't track on this store (0 sessions in both windows while a later
     step has sessions, e.g. View product on a store without product events) gets
     `sessions: null, delta: null`: the card shows it as "not tracked" instead of 0%.
     Say so in the summary in a few words.
   - Use the store's currency symbol for AOV and RPS. If the store has more than one
     currency, show the main one in the card and mention the rest in the summary.
3. Save it with the built-in `generative_ui` skill's workflow (artifact file
   `store-pulse-<domain>.html`, user-facing) and embed it inline with
   `<agent-embed src="file:///<artifact_path>/store-pulse-<domain>.html"></agent-embed>`.

Don't restyle, resize or add sections to the card. It's sized to fit inline (about
360px tall) and uses the host's theme colors.

## Where to next

**Pick the threads, then prefetch them, then show anything.** In Antigravity, any tool
call after the card is shown folds the card into "Worked for …" when the turn ends, and
repeating it makes a second copy on screen. So answer the follow-ups from data fetched
*before* the card goes out:

1. From the numbers, pick 3 threads, each targeting a specific signal (tracking gap,
   drop, surprise, trend, outlier), in the order the summary will mention them. Frame
   each as something to investigate, e.g. "Why did orders fall 23%?". Pick threads that
   session data can answer: a breakdown by device, channel, country or landing page, the
   hourly trend, or the same KPIs over the last 7 days vs the prior 7. If fewer than 3
   stand out, use "How did the store do over the last 7 days?" and "Which channel or
   device moved the most?".
2. Fetch what each thread needs (usually 1 to 3 `noibu_search_sessions` /
   `noibu_get_session_trends` calls each), all threads together in one parallel batch,
   in the same turn as the KPI queries or right after. Work out each answer in your
   thinking.
3. Only then write the card file, and send the summary, card and question.

Call `ask_question` (single choice) in the same response as the summary and card:

- Question: "Want to dig into any of these?"
- The 3 prefetched threads, then **"Not right now"**.

Fallback (no `ask_question`): end the text with

> **Want to dig in?** Reply with a number:
> 1. [thread 1]
> 2. [thread 2]
> 3. [thread 3]

Route the answer:
- **A thread** → answer it from the prefetched data, with **no tool calls**, in plain
  prose and at most one small table. Don't repeat the card or the summary: both are
  still on screen above. End that same response with `ask_question` again: "Want to
  dig into anything else?" with the threads not yet answered, plus **Done** (2 to 4
  options).
- **Something new** (typed under Other, or a thread you couldn't prefetch) → it needs
  tool calls, so route it as a fresh question to the right Noibu skill. The card above
  will fold when the turn ends, so end that final response with a `---` line, the label
  `Store Pulse:` and the card's `<agent-embed>` line (same file; don't rewrite it).
- **"Not right now" / Done / Skip** → one short line ("Okay, I'll leave it here."),
  never an empty response, and end.
