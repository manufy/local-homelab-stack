#!/bin/sh
# Linux: show ntfy messages as desktop notifications (needs libnotify).
# Usage: ntfy-notify.sh
# Expects the ntfy CLI and a read-only token in ~/.secrets/ntfy.token.
set -eu
TOKEN_FILE="${TOKEN_FILE:-$HOME/.secrets/ntfy.token}"
[ -r "$TOKEN_FILE" ] || { echo "missing $TOKEN_FILE"; exit 1; }
TOKEN=$(cat "$TOKEN_FILE")
HOST="${NTFY_HOST:-http://127.0.0.1:2586}"
for topic in kuma updates; do
  /usr/bin/ntfy subscribe --token "$TOKEN" "$HOST/$topic" \
    '/usr/bin/notify-send "${NTFY_TITLE:-ntfy}" "${NTFY_MESSAGE:-}"' &
done
wait
