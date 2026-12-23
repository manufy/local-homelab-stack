#!/bin/sh
# Usage: ntfy-mac-notify.sh
# Subscribes to the "kuma" topic on the local ntfy and passes each message to the script that
# shows the notification in macOS Notification Center.
# Run by the com.example.ntfy-notify LaunchAgent (KeepAlive).
# Read-only token in ~/.secrets/ntfy-mac.token (chmod 600).
set -eu
TOKEN_FILE="$HOME/.secrets/ntfy-mac.token"
[ -r "$TOKEN_FILE" ] || { echo "missing $TOKEN_FILE"; exit 1; }
TOKEN=$(cat "$TOKEN_FILE")
DOMAIN="${DOMAIN:-example.test}"
exec /opt/homebrew/bin/ntfy subscribe --token "$TOKEN" \
  "https://ntfy.$DOMAIN/kuma" \
  "$HOME/dev/homelab/scripts/ntfy-mac-notify-message.sh"
