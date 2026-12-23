#!/bin/bash
# Authentik backup: Postgres + media + stack configuration.
# Usage: authentik-backup.sh [destination]
# Dump is done with pg_dump inside the container; keeps 14 copies.
#
# NOTE: includes ops/.env (Authentik secrets). Destination permissions 700.
set -euo pipefail

OPS="$HOME/dev/stacks/ops"
DST="${1:-$HOME/dev/homelab/backups/authentik}"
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

# Consistent Postgres dump
docker compose -f "$OPS/compose.yaml" exec -T authentik-postgres \
  pg_dump -U authentik -d authentik --clean --if-exists | gzip > "$DST/$TS/db.sql.gz"
gzip -t "$DST/$TS/db.sql.gz"

# Media (icons, avatars, uploads)
tar czf "$DST/$TS/media.tgz" -C "$OPS/dockerdata/authentik" media

# Stack configuration (includes .env with secrets)
cp "$OPS/compose.yaml" "$DST/$TS/"
cp "$OPS/.env" "$DST/$TS/env.bak"
chmod 600 "$DST/$TS/env.bak"

[ -s "$DST/$TS/db.sql.gz" ] || { echo "empty dump"; fail; exit 1; }
[ -s "$DST/$TS/media.tgz" ] || { echo "empty media"; fail; exit 1; }

trap - ERR
cleanup
echo "backup authentik: $DST/$TS ($(du -sh "$DST/$TS" | cut -f1))"

# Rotation: keep the 14 most recent date-named folders (names sort by time).
for old in "$DST"/[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]; do
  if [ -d "$old" ]; then printf '%s\n' "$old"; fi
done | sort -r | tail -n +15 | while IFS= read -r old; do
  rm -rf "${old:?}"
done
