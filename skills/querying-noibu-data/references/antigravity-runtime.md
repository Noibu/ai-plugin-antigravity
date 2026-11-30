# Runtime: Google Antigravity

Read this once per conversation, before the first Noibu call. It describes what this host can and can't do.
Every Noibu skill in this plugin defers to it when it mentions "this host".

## Where you're running

- Google Antigravity: the Antigravity app, the Antigravity IDE, or the Antigravity CLI. The Noibu tools come from the Noibu server this plugin bundles. Each user signs in with their own Noibu account.
- **Calling Noibu tools.** Use `call_mcp_tool` with the Noibu server's name (it is the plugin name plus `_mcp`, for example `noibu_mcp`) and the plain tool name (`noibu_list_domains`, `noibu_search_sessions`, …). Never invent other prefixes.
- **Card surface.** If the built-in `generative_ui` skill is available in this conversation, you're in the Antigravity app and can show cards. Otherwise (IDE, CLI) everything is Markdown.

## Work fast

- **Don't pre-read tool schemas.** Antigravity keeps each Noibu tool's schema in its own file. Read a schema only right before the first call to that tool, and only for tools the current step names. Never read them all up front.
- **Don't read the Noibu server's `instructions.md`.** The `querying-noibu-data` skill already covers everything in it that these skills need.
- **Batch independent calls.** When a step lists several queries that don't depend on each other, issue them together in one turn.
- Don't re-read a skill or reference file you already read in this conversation.
- **Scripts run with `node`, never `python3`.** Node is always there (the Noibu connection needs it); `python3` may not be, and on a Mac without Apple's developer tools calling it opens an install dialog. When you need a script to parse a large tool output or fill a card, write it for Node (`node -e '...'` or a `.mjs` file).

## Work silently

- **Antigravity shows any text you write alongside a tool call.** While a skill is working, write nothing with your tool calls except a status line the skill explicitly asks for (e.g. "Scanning [domain]…"). No candidate lists, classification notes, scoring, query plans, "Now fetching…", "Good data", "Let me analyze" or "Now building the card". Do that reasoning in your thinking, not in message text.
- Pass `call_mcp_tool` `Arguments` as a JSON object with real values, never as a JSON string and never with fields set to `null` (if you lack a value, get it first), and copy any exact call shapes the skill gives instead of building calls from the schema.
- The first substantive text the user sees is the result the skill defines (summary, card, findings), written in the same response as the follow-up question.

## Slash commands

- Skills are invoked as `/<skill-name>`, e.g. `/store-pulse`, `/tech-diagnosis`. When you suggest one, write it that way.

## Noibu issues: always numbered and linked

- **Every time any output mentions a Noibu error issue** (a JavaScript or HTTP error, or a finding tied to one), show its number as a link: `[#209](<issueUrl>)`. That covers chat, tables, lists, cards, follow-ups, exported HTML (`<a href="<issueUrl>">#209</a>`), tickets and PRs. Never describe an issue without its number.
- Take `issueUrl` from the tool result (`noibu_list_priority_errors`, `noibu_search_errors`, `noibu_get_error`). Never build the URL yourself. **Performance opportunities (LCP, CLS, INP findings and detected page-speed issues) never get a link**, even if a URL is available: show their number as plain text, e.g. `#6`. The same goes for detected accessibility issues.
- The only exception is a message written for a third-party vendor: give the number as plain text there, since vendors can't open the Noibu console.

## Output

- **Default:** Markdown in the chat: headers, tables, bullets.
- **Cards (Antigravity app only).** When a skill provides a card template (for example `store-pulse/assets/card.html`), follow the built-in `generative_ui` skill to save it as an HTML artifact and embed it inline with `<agent-embed src="file:///<artifact_path>/<file>.html"></agent-embed>`. Copy the template and replace only its `DATA` block with the numbers you computed. Don't restyle it. Cards are snapshots: the numbers are baked in, and the card can't call Noibu or send messages. Put the summary prose in the chat, not inside the card. Without the `generative_ui` skill, use the skill's Markdown tables instead.
- **What the user sees when.** Message text you write in the same response as a tool call is shown alongside it. Text after the turn's last tool call only appears when the turn ends. So anything the user must see before answering a question has to be written in the same response as the `ask_question` call.
- **What stays on screen.** While the turn runs, everything you've written stays visible. When the turn ends, everything up to the last step that wasn't a plain text response (any tool call other than `ask_question`, or an error) folds into "Worked for …", and only the text responses after it stay visible. So:
  - **Fetch first, then show.** Where a skill says to, fetch everything its follow-ups need (and write their card files) *before* the response that shows the report. Follow-up answers are then text-only responses with no tool calls, and the report stays on screen above them for the rest of the turn.
  - Don't repeat a card in a later response while nothing has folded; it's still on screen.
  - Keep offering choices with `ask_question` after each text-only answer (2 to 4 options; add "Done" when only one real option is left) until the user picks Done or skips.
  - If a follow-up does need a tool call (reading code, writing a file, a Noibu call the skill didn't prefetch), the earlier cards will fold. End the turn's final response with a `---` line, a short label (the skill names it) and the earlier card's `<agent-embed>` line (same file; never rewrite it). A hook checks for this.
  - **Actions that need work after the report start in a new message.** Sharing, exporting, opening a ticket, drafting a PR, or editing files in the workspace all take tool calls, which would fold the report above. When the user picks one, don't start it in this turn: reply with one text-only line (no tool calls, no `ask_question`) that starts with "Reply **[word]**" and says what will happen, e.g. "Reply **share** and I'll write these findings up as a document in this conversation, or tell me where else they should go." Do the work when they reply: that starts a new turn, so everything above stays where it is. In that new turn, don't re-add earlier cards.
  - If the user picks Done, Skip or "Not right now", the final response is one short line (e.g. "Okay, I'll leave it here."). No sign-off like "run it again anytime". **Never send an empty response**: Antigravity rejects it, and the error step folds everything above it away.
- **Questions before the work:** use the `ask_question` tool when you need a choice from a short known list (2 to 4 options) before you can continue: which store, which optional sections, yes/no before a write action. Ask open-ended questions (numbers, narratives, names) as plain text.
- **Offers after a report:** write the report (summary, card or tables) as the message text of one response, and call `ask_question` for the offer in that same response, text first (see "What stays on screen"). Never call `ask_question` in a response that doesn't contain the report it refers to. Where a skill says "plain text" or "no picker", that came from a host without this tool; use `ask_question` here. If it isn't available, end the report with a short numbered list ("Reply with a number: 1. … 2. … 3. …").
- **Files.** Deliverable files (reports, exports, the business-context file) go into the open workspace under `noibu/`, e.g. `noibu/checkout-analysis-example.com-2026-11-13.html`. Create the folder if needed. Name the file and its path in your reply. If no workspace is open, save the deliverable as a conversation artifact (app) or give the content in the chat (IDE, CLI).

## The user's code

- The open workspace is often the storefront codebase: a Shopify theme, a headless frontend, or a platform cartridge. Check it before saying no code is available. Use the file search and read tools to find files, selectors, scripts and templates named in Noibu stack traces or page data.
- When the workspace holds the relevant code, a fix is a concrete file edit the user can review. Make the edit only when they ask for a fix. Never commit, push, merge or deploy unless the user explicitly asks, and run terminal commands only with their approval.
- "Draft a pull request" means: make the edit on a new branch, then open the PR with GitHub tools if they're in the session, or with `git` and `gh` in the terminal if the user approves. If neither is possible, leave the edit on the branch and say so.
- If the workspace isn't the storefront code, say so once in one sentence, and give the fix as a code or config snippet instead.

## Web pages

- Antigravity has a built-in browser the agent can drive, and a URL-reading tool. Use the browser to read live storefront pages when a skill needs rendered content or a page script (read-only: never log in, submit forms, or check out). Otherwise use the URL-reading tool. Read only what the skill needs, such as script `src` attributes or headings, and discard the rest.

## Scheduling

- **In a scheduled run** (the prompt says it's a scheduled run), nobody is there to answer: show the report as usual but don't call `ask_question` or offer follow-ups.

- In the Antigravity app, set the schedule up yourself: read the built-in `automation` skill (`~/.gemini/antigravity/builtin/skills/automation/SKILL.md`) and follow it in this conversation. Don't tell the user to type `/automation`.
  - The task prompt is already known: a self-contained line that reruns the same skill for the same domain, e.g. "Run /store-pulse for www.example.com and show the Store Pulse card. This is a scheduled run: nobody is there to answer, so don't ask any questions." Skip the skill's "what should the task do" step.
  - Skip any question the user already answered: "every weekday morning" fixes the days (Mon–Fri), so ask only the time, with `ask_question` (e.g. 8:00 AM / 9:00 AM / 10:00 AM). Use the user's local time zone.
  - When it's created, say so **once**, in one short paragraph: the automation's name, the schedule with its time zone, that it has to be switched on in the Automations dashboard (with the dashboard link the automation skill gives), and in the same response one `ask_question`: "Run a test now?" (Yes, run a test now / No, I'll switch it on myself). Don't repeat the confirmation, and don't show the report card again: this is a setup chat, not a report.
- The IDE and CLI have no recurring runs: suggest rerunning the slash command instead.

## Not available on this host

- **Saved live dashboards.** Cards are snapshots; every run is a fresh read.
- **Email, Slack or ticket delivery**, unless those tools are already in the session. Never name a missing integration.

## Connection problems

- If a `noibu_*` call fails because the user isn't signed in, or no Noibu tools are present, send them to `/setup-noibu`. Don't retry in a loop.
