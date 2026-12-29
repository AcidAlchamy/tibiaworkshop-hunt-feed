#!/bin/sh
# Tibia Workshop hunt feed, for Linux and macOS. https://tibiaworkshop.com/tools/hunts/
# Source and history: https://github.com/AcidAlchamy/tibiaworkshop-hunt-feed (MIT)
#
# What it does: watches the folder where the Tibia client saves hunting sessions (Hunt Analyser > save), and sends each
# new or changed session file to your Tibia Workshop account. It reads nothing else, installs nothing and touches neither
# the game nor its memory. Press Ctrl+C and it is gone. Needs curl.
#
#   TW_KEY        your Tibia Workshop API key (made on https://tibiaworkshop.com/account/; the account must be on Pro)
#   TW_CHARACTER  the character these hunts belong to (one you proved on your account)
#   TW_FOLDER     where the client saves sessions; the usual places are tried when left out
#
#   TW_KEY=tw_... TW_CHARACTER="Your Name" sh feed.sh
set -u
SITE="${TW_SITE:-https://tibiaworkshop.com}"
KEY="${TW_KEY:-}"; NAME="${TW_CHARACTER:-}"; EVERY="${TW_EVERY:-30}"
[ -n "$KEY" ] && [ -n "$NAME" ] || { echo 'Set TW_KEY and TW_CHARACTER. See the top of this file.'; exit 1; }
command -v curl >/dev/null 2>&1 || { echo 'This needs curl.'; exit 1; }
FOLDER="${TW_FOLDER:-}"
if [ -z "$FOLDER" ]; then
  for d in "$HOME/.local/share/CipSoft GmbH/Tibia/packages/Tibia/log" "$HOME/Library/Application Support/CipSoft GmbH/Tibia/packages/Tibia.app/Contents/Resources/log" "$HOME/Library/Application Support/CipSoft GmbH/Tibia/packages/Tibia/log"; do
    [ -d "$d" ] && FOLDER="$d" && break
  done
fi
[ -d "$FOLDER" ] || { echo 'The folder with the hunting sessions was not found. Give it as TW_FOLDER.'; exit 1; }
SEEN="$(mktemp)"; HEAD="$(mktemp)"; chmod 600 "$HEAD"
printf 'Authorization: Bearer %s\n' "$KEY" > "$HEAD"                      # the key goes to curl in a file only you can read, not on its command line
trap 'rm -f "$SEEN" "$HEAD"' EXIT; trap 'exit 0' INT TERM
mark() { ls -l "$1" 2>/dev/null | awk '{print $5 "/" $6 $7 $8}'; }
send() {
  esc=$(printf '%s' "$NAME" | sed 's/\\/\\\\/g; s/"/\\"/g')
  out=$( { printf '{"character":"%s","file":"%s","session":' "$esc" "$(basename "$1")"; cat "$1"; printf '}'; } | curl -sS -m 30 -w '\n%{http_code}' -X POST "$SITE/api/hunts/ingest" -H @"$HEAD" -H 'Content-Type: application/json; charset=utf-8' --data-binary @- 2>&1 )
  code=$(printf '%s' "$out" | tail -n 1)
  printf '%s %s: %s\n' "$(date +%H:%M:%S)" "$(basename "$1")" "$(printf '%s' "$out" | sed '$d')"
  case "$code" in 401|402|403) echo 'Stopped: the key or the character was refused. Fix it on /account/ and start again.'; exit 1;; esac
}
echo "Tibia Workshop hunt feed for $NAME. Watching $FOLDER"
echo 'Save a session from the Hunt Analyser and it is sent. Press Ctrl+C to stop.'
for f in "$FOLDER"/Hunting_Session_*.json; do [ -f "$f" ] && printf '%s %s\n' "$f" "$(mark "$f")" >> "$SEEN"; done   # what is already there is not sent again
while :; do
  sleep "$EVERY"
  for f in "$FOLDER"/Hunting_Session_*.json; do
    [ -f "$f" ] || continue
    m="$(mark "$f")"
    grep -qxF "$f $m" "$SEEN" && continue
    printf '%s %s\n' "$f" "$m" >> "$SEEN"
    send "$f"
  done
done
