#!/bin/sh
# Usage: pki-unseal.sh
# Unseals OpenBao if sealed. Launched by the
# com.example.homelab.pki-unseal LaunchAgent (or the systemd timer) at login and
# every 5 minutes.
# The unseal share lives in ~/.secrets/pki/unseal (chmod 600).
# Limit: if the container is missing or the share is invalid it does nothing and
# records it in the log.

set -eu

SECRET="$HOME/.secrets/pki/unseal"
CONTAINER="pki-openbao"
DOCKER="$(command -v docker || echo /usr/local/bin/docker)"

if [ -d "$HOME/Library/Logs" ]; then
    LOG="$HOME/Library/Logs/pki-unseal.log"
else
    LOG="${XDG_STATE_HOME:-$HOME/.local/state}/homelab/pki-unseal.log"
    mkdir -p "$(dirname "$LOG")"
fi

[ -r "$SECRET" ] || exit 0

status=$("$DOCKER" exec -e BAO_ADDR=http://127.0.0.1:8200 "$CONTAINER" bao status -format=json 2>/dev/null || true)
if ! printf '%s' "$status" | grep -q '"sealed"[[:space:]]*:[[:space:]]*true'; then
    exit 0
fi

key=$(cat "$SECRET")
if "$DOCKER" exec -e BAO_ADDR=http://127.0.0.1:8200 "$CONTAINER" bao operator unseal "$key" >/dev/null 2>&1; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') unsealed" >> "$LOG"
else
    msg="$(date '+%Y-%m-%d %H:%M:%S') unseal failed"
    echo "$msg" >> "$LOG"
    echo "$msg" >&2
    exit 1
fi
