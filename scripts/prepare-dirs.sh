#!/bin/bash
# Create the dockerdata directories and, on Linux, give the non-root containers
# ownership of theirs. Idempotent; uses sudo only when it has to.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1

# Every directory the compose files bind-mount.
ALL=(
  stacks/dns/dockerdata/technitium
  stacks/ntfy/dockerdata/ntfy
  stacks/pki/dockerdata/openbao
  stacks/ops/dockerdata/dozzle
  stacks/ops/dockerdata/uptime-kuma
  stacks/ops/dockerdata/npmplus
  stacks/ops/dockerdata/authentik/media
  stacks/ops/dockerdata/authentik/certs
  stacks/ops/dockerdata/authentik/postgres
  stacks/ops/dockerdata/authentik/redis
)

# dir:uid:gid — only the containers that do not run as root.
OWNED=(
  stacks/pki/dockerdata/openbao:100:1000
)

for d in "${ALL[@]}"; do
  mkdir -p "$d"
done
echo "created the dockerdata directories"

if [ "$(uname -s)" != "Linux" ]; then
  echo "not Linux: the Docker VM handles ownership, nothing else to do"
  exit 0
fi

status=0
for entry in "${OWNED[@]}"; do
  dir="${entry%%:*}"
  rest="${entry#*:}"
  uid="${rest%%:*}"
  gid="${rest#*:}"
  owner="$(stat -c '%u:%g' "$dir" 2>/dev/null)"
  if [ "$owner" = "$uid:$gid" ]; then
    echo "ok      $dir ($owner)"
    continue
  fi
  if [ "$(id -u)" -eq 0 ]; then
    chown -R "$uid:$gid" "$dir" && echo "chown   $dir -> $uid:$gid"
  elif sudo -n true 2>/dev/null; then
    sudo chown -R "$uid:$gid" "$dir" && echo "chown   $dir -> $uid:$gid"
  else
    echo "todo    sudo chown -R $uid:$gid $dir" >&2
    status=1
  fi
done

exit "$status"
