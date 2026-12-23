#!/bin/bash
# Report the placeholders that only you can replace when adapting this template.
# Usage: fork-check.sh
# See docs/fork-checklist.md.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1

pending=0

check() {
  path="$1"
  pattern="$2"
  label="$3"
  if [ ! -e "$path" ]; then
    printf '  skip  %s (missing)\n' "$label"
    return
  fi
  if grep -rq -- "$pattern" "$path" 2>/dev/null; then
    printf '  todo  %s\n' "$label"
    pending=$((pending + 1))
  else
    printf '  ok    %s\n' "$label"
  fi
}

echo "placeholders (docs/fork-checklist.md)"
check stacks/pki/config.hcl 'api_addr *= *"https://pki\.example\.test"' \
  'stacks/pki/config.hcl: api_addr'
check stacks/ntfy/server.yml 'base-url: *"https://ntfy\.example\.test"' \
  'stacks/ntfy/server.yml: base-url'
check stacks/pki/ca-site/index.html 'PASTE_FINGERPRINT_HERE' \
  'stacks/pki/ca-site/index.html: CA fingerprint'
check stacks/ops/config.yaml 'your-model-id' \
  'stacks/ops/config.yaml: model ids'
check contrib/launchd 'YOURUSER' \
  'contrib/launchd: YOURUSER'
check contrib/launchd 'com\.example\.homelab' \
  'contrib/launchd: unit labels'
check contrib/systemd 'YOURUSER' \
  'contrib/systemd: YOURUSER'

echo
if [ "$pending" -eq 0 ]; then
  echo "nothing left to replace"
  exit 0
fi
echo "$pending placeholder(s) left"
exit 1
