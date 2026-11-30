#!/bin/sh
# Stop hook (Noibu plugin): runs keep-cards-visible.js with Node.
# The plugin already needs Node for its MCP bridge. Apps opened from the Dock
# don't inherit the shell PATH, so look in the usual install folders too.
# No Node found, or any error: allow the stop (fails open).
IN=$(cat)
stop() { printf '{"decision":"stop"}\n'; exit 0; }
NODE=$(command -v node 2>/dev/null)
if [ -z "$NODE" ]; then
  for p in /opt/homebrew/bin/node /usr/local/bin/node "$HOME/.volta/bin/node" "$HOME/.local/bin/node"; do
    [ -x "$p" ] && NODE=$p && break
  done
fi
if [ -z "$NODE" ] && [ -d "$HOME/.nvm/versions/node" ]; then
  NODE=$(ls -d "$HOME"/.nvm/versions/node/*/bin/node 2>/dev/null | tail -1)
fi
[ -n "$NODE" ] && [ -x "$NODE" ] || stop
DIR=$(dirname "$0")
OUT=$(printf '%s' "$IN" | "$NODE" "$DIR/keep-cards-visible.js" 2>/dev/null) || stop
[ -n "$OUT" ] || stop
printf '%s\n' "$OUT"
