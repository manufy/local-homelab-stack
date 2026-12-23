#!/bin/sh
# Usage: internal to ntfy-mac-notify.sh
# Reads NTFY_TITLE/NTFY_MESSAGE/NTFY_TOPIC and shows the notification with
# Terminal Notifier (app with its own bundle id and granted permission).
# Requires terminal-notifier; see docs/platforms.md ("Notifications (macOS)").
# Leaves a log entry to verify delivery.
set -u
title="${NTFY_TITLE:-ntfy}"
message="${NTFY_MESSAGE:-}"
printf '%s | %s | %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$title" "$message" \
  >> "$HOME/Library/Logs/ntfy-notify-messages.log"
"$HOME/Applications/homelab/Terminal Notifier.app/Contents/MacOS/terminal-notifier" \
  -title "$title" -message "$message" -group "example-${NTFY_TOPIC:-kuma}" \
  -sound default >/dev/null 2>&1 || true
