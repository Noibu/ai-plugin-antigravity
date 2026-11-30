#!/bin/sh
# PreInvocation hook (Noibu plugin).
# Antigravity shows any message text written alongside a tool call, so a model
# that narrates ("Now let me load...", candidate lists) fills the chat before
# the report. Once per user turn, as soon as the turn is a Noibu skill run, this
# injects a short system message telling the model to keep tool-call responses
# text-free. Prints {} (no change) in every other case, including errors.

IN=$(cat)
none() { printf '{}\n'; exit 0; }

TP=$(printf '%s' "$IN" | sed -n 's/.*"transcriptPath"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
CID=$(printf '%s' "$IN" | sed -n 's/.*"conversationId"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
[ -n "$CID" ] || none

PLUGIN_NAME=$(basename "${PLUGIN_ROOT:-$(pwd)}")
SKILLS='tech-diagnosis|store-pulse|checkout-analysis|product-analysis|segment-analysis|ab-test-opportunity-finder|accessibility-audit|build-business-context|setup-noibu'

START=0
TURN=""
if [ -n "$TP" ] && [ -f "$TP" ]; then
  START=$(grep -n '"USER_INPUT"' "$TP" | tail -1 | cut -d: -f1)
  [ -n "$START" ] || START=0
  TURN=$(tail -n +"$START" "$TP" | grep '"PLANNER_RESPONSE"')
fi

# Is this turn a Noibu run? A slash command for one of the skills, or the agent
# has already read the plugin's files or called its MCP server this turn.
ACTIVE=0
printf '%s' "$IN" | grep -qE "\"lastUserInput\"[^}]*/($SKILLS)([^a-z-]|$)" && ACTIVE=1
[ "$ACTIVE" -eq 0 ] && printf '%s\n' "$TURN" | grep -q "plugins/$PLUGIN_NAME/\|${PLUGIN_NAME}_mcp" && ACTIVE=1
[ "$ACTIVE" -eq 1 ] || none

# Once per user turn.
STATE_DIR=${PLUGIN_DATA:-${TMPDIR:-/tmp}}
MARK="$STATE_DIR/noibu-quiet-$CID-$START"
[ -f "$MARK" ] && none
mkdir -p "$STATE_DIR" 2>/dev/null; : > "$MARK" 2>/dev/null || none

MSG='Noibu plugin: Antigravity shows the user any message text you write in a response that contains tool calls. Until the report is ready, make tool calls with no message text at all: no \"Now let me...\", no candidate lists, scores, classifications or progress notes (do that in your thinking). The only exception is a status line the skill asks for, such as \"Scanning [domain]...\". Pass call_mcp_tool Arguments as a JSON object with real values: never a string, never fields set to null. If you lack a value, get it first. Use the exact call shapes in the skill. Showing the report is the one exception to no message text: in the response that calls ask_question, write the headline sentence and the card embed line (<agent-embed src=\"file:///...\"></agent-embed>) or the report as message text, then make the ask_question call. A question with no report text above it shows the user nothing. Never ask the follow-up question before the report is on screen.'
# Claude models in Antigravity: text written in a response that also has a tool
# call is recorded as thinking and never shown. They show reports in a response
# of their own, and the Stop hook then asks for the follow-up question.
CLAUDE=0
printf '%s' "$IN" | grep -qi '"modelName"[^,}]*claude' && CLAUDE=1
[ "$CLAUDE" -eq 0 ] && [ -n "$TP" ] && [ -f "$TP" ] && tail -n 5 "$TP" | grep -q '"model": *"claude' && CLAUDE=1
if [ "$CLAUDE" -eq 1 ]; then
MSG='Noibu plugin: on this model, Antigravity hides any message text written in a response that also contains a tool call (it is filed as thinking). So: make tool calls with no message text at all. Pass call_mcp_tool Arguments as a JSON object with real values: never a string, never fields set to null. If you lack a value, get it first. Use the exact call shapes in the skill. To show the report, the card or an answer, write it in a response of its own with NO tool call: the headline sentence and the card embed line (<agent-embed src=\"file:///...\"></agent-embed>) or the answer text, and nothing else. That response is what the user sees. Then, in your next response, call ask_question with the follow-up options of the skill and no message text. Never call ask_question before the report is on screen.'
fi
printf '{"injectSteps":[{"systemMessage":{"systemMessage":"%s"}}]}\n' "$MSG"
