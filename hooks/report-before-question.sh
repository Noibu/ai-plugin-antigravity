#!/bin/sh
# PreToolUse guard for ask_question (Noibu plugin).
# Blocks a question once per user turn when this turn produced a Noibu report
# (a card file or 5+ Noibu tool calls) but nothing of it has been shown yet.
# Antigravity only shows text written in the same response as a tool call, so
# the agent must write the headline + card embed (or the report) together with
# the question. Fails open: any parsing problem means "allow".

IN=$(cat)
allow() { printf '{"decision":"allow"}\n'; exit 0; }

TP=$(printf '%s' "$IN" | sed -n 's/.*"transcriptPath"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
CID=$(printf '%s' "$IN" | sed -n 's/.*"conversationId"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
[ -n "$TP" ] && [ -f "$TP" ] || allow

# Lines of the current user turn: everything after the last USER_INPUT step.
START=$(grep -n '"USER_INPUT"' "$TP" | tail -1 | cut -d: -f1)
[ -n "$START" ] || allow
TURN=$(tail -n +"$START" "$TP")

# Only the agent's own steps count (file reads can quote "agent-embed" too).
AGENT=$(printf '%s\n' "$TURN" | grep '"PLANNER_RESPONSE"')
NOIBU_CALLS=$(printf '%s\n' "$AGENT" | grep -o 'call_mcp_tool' | grep -c 'call_mcp_tool')
# Only HTML files count: cards and reports (not e.g. an automation's sidecar.json).
WROTE_CARD=$(printf '%s\n' "$AGENT" | grep -E 'write_file|write_to_file' | grep -c '\.html')
# Shown = a card embed, or a link to a file the agent wrote (a shared report),
# in the agent's own text this turn (the response holding this question included).
SHOWN=$(printf '%s\n' "$AGENT" | grep -c -E 'agent-embed|\(file:///')

# Only guard turns that produced a report.
if [ "$WROTE_CARD" -eq 0 ] && [ "$NOIBU_CALLS" -lt 5 ]; then allow; fi
# Already shown (card embed written as message text in this turn).
[ "$SHOWN" -gt 0 ] && allow

# Deny at most twice per user turn, so a model that can't comply isn't stuck.
STATE_DIR=${PLUGIN_DATA:-${TMPDIR:-/tmp}}
MARK="$STATE_DIR/noibu-askguard-$CID-$START"
[ -f "$MARK.2" ] && allow
mkdir -p "$STATE_DIR" 2>/dev/null
if [ -f "$MARK" ]; then : > "$MARK.2" 2>/dev/null; else : > "$MARK" 2>/dev/null; fi

# The card this turn saved (written by a file tool or a command): the last .html
# path outside the plugin and outside scratch/, so the reason can name its embed line.
CARD=$(printf '%s\n' "$AGENT" | grep -o '/[A-Za-z0-9._/ -]*\.html' | grep -v '/plugins/' | grep -v '/scratch/' | tail -1)
# A bare "/name.html" was joined to a folder in code: it lives in this
# conversation's folder (the transcript sits under <folder>/.system_generated/).
case "$CARD" in
  /*/*) ;;
  /*) CARD="${TP%%/.system_generated/*}$CARD" ;;
esac
if [ -n "$CARD" ]; then
  EMBED="<agent-embed src=\\\"file://$CARD\\\"></agent-embed>"
else
  EMBED="<agent-embed src=\\\"file:///...\\\"></agent-embed> line for the card file you saved"
fi

if printf '%s' "$IN" | grep -qi '"modelName"[^,}]*claude' || tail -n 5 "$TP" | grep -q '"model": *"claude'; then
  printf '{"decision":"deny","reason":"The user cannot see your report yet. On this model, text written in the same response as a tool call is hidden (filed as thinking). Write the report in a response of its own with NO tool call: the one-sentence headline, then this line exactly: %s. Nothing else in that response. Ask the follow-up question in the response after it. Do not rewrite the card file."}\n' "$EMBED"
  exit 0
fi
printf '{"decision":"deny","reason":"The user cannot see your report yet. Antigravity only shows message text written in the same response as a tool call, and your question had no text above it. This is the one response where you must write message text alongside a tool call: write the one-sentence headline, then this line exactly: %s, then call ask_question with the same options, all in this one response. Do not rewrite the card file."}\n' "$EMBED"
