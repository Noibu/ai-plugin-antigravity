#!/bin/sh
# PreInvocation hook (Noibu plugin): keeps the plugin up to date.
# At most once an hour it checks the version in the Noibu repo's plugin.json.
# When it differs from this copy's, it updates in the background: a git pull
# for a git clone, otherwise a fresh download of the repo that replaces this
# folder. New conversations pick up the update. It never blocks the turn, and
# any error leaves the installed copy as it was.
# Turn it off: create ~/.gemini/noibu-plugin-update/disabled

REPO=Noibu/ai-plugin-antigravity
RAW_URL=${NOIBU_UPDATE_RAW_URL:-https://raw.githubusercontent.com/$REPO/main/plugin.json}
TAR_URL=${NOIBU_UPDATE_TAR_URL:-https://codeload.github.com/$REPO/tar.gz/refs/heads/main}
STATE="$HOME/.gemini/noibu-plugin-update"
LOG="$STATE/update.log"

version() { sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$1" 2>/dev/null | head -1; }
log() { printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$LOG" 2>/dev/null; }

worker() {
  DIR=$1
  mkdir "$STATE/lock" 2>/dev/null || exit 0
  trap 'rmdir "$STATE/lock" 2>/dev/null' EXIT INT TERM
  : > "$STATE/last-check"
  LOCAL=$(version "$DIR/plugin.json")
  REMOTE=$(curl -fsSL --max-time 15 "$RAW_URL" 2>/dev/null | sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -1)
  [ -n "$LOCAL" ] && [ -n "$REMOTE" ] && [ "$LOCAL" != "$REMOTE" ] || exit 0

  # Git clone of this repo: pull.
  if [ -d "$DIR/.git" ] && git -C "$DIR" remote get-url origin 2>/dev/null | grep -qi "$REPO"; then
    if git -C "$DIR" pull --ff-only -q >/dev/null 2>&1; then log "updated $LOCAL -> $(version "$DIR/plugin.json") (git pull)"
    else log "git pull failed in $DIR (local changes?)"; fi
    exit 0
  fi

  # Anything else: download, check, then swap the folder in one rename.
  NEW=$(mktemp -d "$STATE/new.XXXXXX") || exit 0
  if ! curl -fsSL --max-time 120 "$TAR_URL" 2>/dev/null | tar -xzf - -C "$NEW" --strip-components=1 2>/dev/null \
     || ! grep -q '"name"[[:space:]]*:[[:space:]]*"noibu"' "$NEW/plugin.json" 2>/dev/null \
     || [ "$(version "$NEW/plugin.json")" != "$REMOTE" ] || [ ! -f "$NEW/hooks.json" ] || [ ! -d "$NEW/skills" ]; then
    rm -rf "$NEW"; log "download of $REMOTE failed or looked wrong; kept $LOCAL"; exit 0
  fi
  # Keep any hidden files Antigravity may have added to the folder.
  for f in "$DIR"/.[!.]*; do
    [ -e "$f" ] || continue
    b=$(basename "$f"); [ "$b" = ".git" ] && continue
    [ -e "$NEW/$b" ] || cp -Rp "$f" "$NEW/$b" 2>/dev/null
  done
  OLD="$STATE/old.$$"
  if mv "$DIR" "$OLD" 2>/dev/null; then
    if mv "$NEW" "$DIR" 2>/dev/null; then rm -rf "$OLD"; log "updated $LOCAL -> $REMOTE (download)"
    else mv "$OLD" "$DIR"; rm -rf "$NEW"; log "swap failed; kept $LOCAL"; fi
  else rm -rf "$NEW"; log "could not replace $DIR; kept $LOCAL"; fi
}

if [ "$1" = "--worker" ]; then worker "$2"; exit 0; fi

# Hook entry: answer at once, check in the background at most once an hour.
cat >/dev/null
printf '{}\n'
DIR=$(cd "${PLUGIN_ROOT:-$(pwd)}" 2>/dev/null && pwd) || exit 0
[ -f "$DIR/plugin.json" ] || exit 0
mkdir -p "$STATE" 2>/dev/null || exit 0
[ -e "$STATE/disabled" ] && exit 0
[ -n "$(find "$STATE/last-check" -mmin -60 2>/dev/null)" ] && exit 0
# A lock older than 30 minutes is left over from a killed run.
[ -n "$(find "$STATE/lock" -maxdepth 0 -mmin +30 2>/dev/null)" ] && rmdir "$STATE/lock" 2>/dev/null
command -v curl >/dev/null 2>&1 || exit 0
nohup sh "$DIR/hooks/auto-update.sh" --worker "$DIR" </dev/null >/dev/null 2>&1 &
exit 0
