#!/bin/bash
# Internal CA (OpenBao) backup for the pki stack.
# Usage: pki-backup.sh [destination]
# Stores a Raft snapshot, the secrets in ~/.secrets/pki and the stack
# configuration. Keeps 14 copies.
#
# NOTE: snapshot + ~/.secrets/pki allow recovering the CA (they include the unseal
# share and the root token). The directory is created with 700 permissions.
set -euo pipefail

STACK="$HOME/dev/stacks/pki"
SECRETS="$HOME/.secrets/pki"
DST="${1:-$HOME/dev/homelab/backups/pki}"
TS="$(date +%Y%m%d-%H%M%S)"
LOCK="$DST/.lock"
export PATH="/usr/local/bin:/usr/bin:/bin:/opt/homebrew/bin"

mkdir -p "$DST"
chmod 700 "$DST"
if ! mkdir "$LOCK" 2>/dev/null; then
  echo "backup already running ($LOCK); exiting"
  exit 0
fi

cleanup() { rmdir "$LOCK" 2>/dev/null || true; }
fail() { rm -rf "${DST:?}/${TS:?}"; cleanup; }
trap fail ERR

mkdir -p "$DST/$TS"
chmod 700 "$DST/$TS"

# Raft snapshot (written to the volume, then moved to the destination)
SNAP="/openbao/data/raft-backup.snap"
BAO_TOKEN="$(cat "$SECRETS/root-token")"
docker exec -e BAO_ADDR=http://127.0.0.1:8200 -e BAO_TOKEN="$BAO_TOKEN" \
  pki-openbao bao operator raft snapshot save "$SNAP" >/dev/null
mv "$STACK/dockerdata/openbao/raft-backup.snap" "$DST/$TS/raft.snap"

# Secrets (unseal share, tokens, current certificate and key)
cp -a "$SECRETS" "$DST/$TS/secrets"
chmod -R go-rwx "$DST/$TS/secrets"

# Stack configuration
cp "$STACK/compose.yaml" "$STACK/config.hcl" "$DST/$TS/"
cp -a "$STACK/ca-site" "$DST/$TS/ca-site"

[ -s "$DST/$TS/raft.snap" ] || { echo "empty snapshot"; fail; exit 1; }
[ -s "$DST/$TS/secrets/unseal" ] || { echo "missing unseal share"; fail; exit 1; }

trap - ERR
cleanup
echo "backup pki: $DST/$TS ($(du -sh "$DST/$TS" | cut -f1))"

# Rotation: keep the 14 most recent date-named folders (names sort by time).
for old in "$DST"/[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]; do
  if [ -d "$old" ]; then printf '%s\n' "$old"; fi
done | sort -r | tail -n +15 | while IFS= read -r old; do
  rm -rf "${old:?}"
done
