#!/bin/bash
# NPMplus panel backup (config, database and certificates).
# Usage: npmplus-backup.sh [destination]
# Consistent copy of database.sqlite and the rest of /data, with a lock and
# 14-copy rotation.
set -euo pipefail

SRC="$HOME/dev/stacks/ops/dockerdata/npmplus"
DST="${1:-$HOME/dev/homelab/backups/npmplus}"
TS="$(date +%Y%m%d-%H%M%S)"
LOCK="$DST/.lock"
export PATH="/usr/local/bin:/usr/bin:/bin:/opt/homebrew/bin"
SQLITE3="$(command -v sqlite3 || echo /usr/bin/sqlite3)"

mkdir -p "$DST"
chmod 700 "$DST"
if ! mkdir "$LOCK" 2>/dev/null; then
  echo "backup already running ($LOCK); exiting"
  exit 0
fi

cleanup() { rmdir "$LOCK" 2>/dev/null || true; }
fail() { rm -rf "${DST:?}/${TS:?}"; cleanup; }
trap fail ERR

[ -d "$SRC" ] || { echo "missing $SRC"; fail; exit 1; }
mkdir -p "$DST/$TS"
chmod 700 "$DST/$TS"

# Consistent database
if [ -f "$SRC/npmplus/database.sqlite" ]; then
  "$SQLITE3" "$SRC/npmplus/database.sqlite" ".backup \"$DST/$TS/database.sqlite\""
else
  echo "warning: no database.sqlite"
fi

# Remaining data (nginx, tls, custom_nginx, keys.json...)
tar czf "$DST/$TS/data.tgz" -C "$SRC" \
  --exclude 'npmplus/database.sqlite' .

[ -s "$DST/$TS/data.tgz" ] || { echo "empty tar"; fail; exit 1; }
[ -s "$DST/$TS/database.sqlite" ] || { echo "empty database"; fail; exit 1; }

trap - ERR
cleanup
echo "backup npmplus: $DST/$TS ($(du -sh "$DST/$TS" | cut -f1))"

# Rotation: keep the 14 most recent date-named folders (names sort by time).
for old in "$DST"/[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]; do
  if [ -d "$old" ]; then printf '%s\n' "$old"; fi
done | sort -r | tail -n +15 | while IFS= read -r old; do
  rm -rf "${old:?}"
done
