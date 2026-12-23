#!/bin/bash
# Verify the most recent backup of each service without restoring it.
# Usage: restore-test.sh [backup-root]
# Checks sqlite integrity, gzip/tar integrity and the presence of key files.
set -uo pipefail

BASE="${1:-$HOME/dev/homelab/backups}"
problems=0

ok()   { printf '  ok    %s\n' "$1"; }
warn() { printf '  warn  %s\n' "$1"; }
bad()  { printf '  FAIL  %s\n' "$1"; problems=$((problems + 1)); }

latest() {
  for d in "$1"/[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]; do
    if [ -d "$d" ]; then printf '%s\n' "$d"; fi
  done | sort -r | sed -n '1p'
}

check_sqlite() {
  file="$1"
  label="$2"
  if [ ! -s "$file" ]; then
    bad "$label: $(basename "$file") missing or empty"
    return
  fi
  if ! command -v sqlite3 >/dev/null 2>&1; then
    warn "$label: sqlite3 not installed, skipped"
    return
  fi
  out="$(sqlite3 "$file" 'pragma integrity_check' 2>&1 | sed -n '1p')"
  if [ "$out" = "ok" ]; then
    ok "$label: sqlite integrity ok"
  else
    bad "$label: sqlite integrity '$out'"
  fi
}

check_gzip() {
  file="$1"
  label="$2"
  if [ ! -s "$file" ]; then
    bad "$label: $(basename "$file") missing or empty"
    return
  fi
  if gzip -t "$file" 2>/dev/null; then
    ok "$label: gzip ok"
  else
    bad "$label: gzip corrupt"
  fi
}

check_tar() {
  file="$1"
  label="$2"
  if [ ! -s "$file" ]; then
    bad "$label: $(basename "$file") missing or empty"
    return
  fi
  if tar tzf "$file" >/dev/null 2>&1; then
    ok "$label: tar ok"
  else
    bad "$label: tar corrupt"
  fi
}

check_file() {
  file="$1"
  label="$2"
  if [ -s "$file" ]; then
    ok "$label: $(basename "$file") present"
  else
    bad "$label: $(basename "$file") missing or empty"
  fi
}

echo "backups in $BASE"

dir="$(latest "$BASE/npmplus")"
if [ -z "$dir" ]; then
  warn "npmplus: no backups"
else
  echo "npmplus ($(basename "$dir"))"
  check_sqlite "$dir/database.sqlite" npmplus
  check_tar "$dir/data.tgz" npmplus
fi

dir="$(latest "$BASE/authentik")"
if [ -z "$dir" ]; then
  warn "authentik: no backups"
else
  echo "authentik ($(basename "$dir"))"
  check_gzip "$dir/db.sql.gz" authentik
  check_tar "$dir/media.tgz" authentik
  check_file "$dir/env.bak" authentik
fi

dir="$(latest "$BASE/pki")"
if [ -z "$dir" ]; then
  warn "pki: no backups"
else
  echo "pki ($(basename "$dir"))"
  check_file "$dir/raft.snap" pki
  check_file "$dir/secrets/unseal" pki
  check_file "$dir/ca-site/CA.pem" pki
fi

dir="$(latest "$BASE/openwebui")"
if [ -z "$dir" ]; then
  warn "openwebui: no backups"
else
  echo "openwebui ($(basename "$dir"))"
  check_sqlite "$dir/webui.db" openwebui
  check_file "$dir/config.json" openwebui
fi

echo
if [ "$problems" -eq 0 ]; then
  echo "no problems found"
  exit 0
fi
echo "$problems problem(s) found"
exit 1
