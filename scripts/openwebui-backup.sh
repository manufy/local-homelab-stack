#!/bin/bash
# Consistent Open WebUI backup without stopping the app.
# Usage: openwebui-backup.sh [destination]
# Copies webui.db (sqlite3 .backup), config.json and vector_db (sqlite .backup +
# segments), with a lock to avoid overlap and 14-copy rotation.
set -euo pipefail

BASE="$HOME/Library/Application Support/open-webui"
DATA="$BASE/data"
DST="${1:-$BASE/backups}"
TS="$(date +%Y%m%d-%H%M%S)"
LOCK="$DST/.lock"
SQLITE3="$(command -v sqlite3 || echo /usr/bin/sqlite3)"

mkdir -p "$DST"
if ! mkdir "$LOCK" 2>/dev/null; then
  echo "backup already running ($LOCK); exiting"
  exit 0
fi

cleanup() { rmdir "$LOCK" 2>/dev/null || true; }
fail() { rm -rf "${DST:?}/${TS:?}"; cleanup; }
trap fail ERR

[ -f "$DATA/webui.db" ] || { echo "No webui.db found"; fail; exit 1; }

mkdir -p "$DST/$TS"

# Consistent webui.db
"$SQLITE3" "$DATA/webui.db" ".backup \"$DST/$TS/webui.db\""

# App config
if [ -f "$BASE/config.json" ]; then
  cp "$BASE/config.json" "$DST/$TS/config.json"
else
  echo "warning: no config.json"
fi

# vector_db: consistent sqlite + segments
if [ -f "$DATA/vector_db/chroma.sqlite3" ]; then
  mkdir -p "$DST/$TS/vector_db"
  "$SQLITE3" "$DATA/vector_db/chroma.sqlite3" ".backup \"$DST/$TS/vector_db/chroma.sqlite3\""
  for d in "$DATA/vector_db"/*/; do
    [ -d "$d" ] && cp -R "$d" "$DST/$TS/vector_db/"
  done
else
  echo "warning: no vector_db"
fi

# Minimal verification
[ -s "$DST/$TS/webui.db" ] || { echo "invalid backup: $DST/$TS/webui.db"; fail; exit 1; }

trap - ERR
cleanup
echo "backup: $DST/$TS ($(du -sh "$DST/$TS" | cut -f1))"

# Rotation: keep the 14 most recent date-named folders.
# Rotation: keep the 14 most recent date-named folders (names sort by time).
for old in "$DST"/[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]; do
  if [ -d "$old" ]; then printf '%s\n' "$old"; fi
done | sort -r | tail -n +15 | while IFS= read -r old; do
  rm -rf "${old:?}"
done
