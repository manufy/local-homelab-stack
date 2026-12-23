#!/bin/bash
# Preflight check: what the stack needs before `make up`.
# Usage: doctor.sh
# Exits non-zero when something must be fixed.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1

STACKS="dns pki ops ntfy"
NETWORK="ops-stack_default"
problems=0

ok()   { printf '  ok    %s\n' "$1"; }
warn() { printf '  warn  %s\n' "$1"; }
bad()  { printf '  FAIL  %s\n' "$1"; problems=$((problems + 1)); }

port_in_use() {
  if command -v lsof >/dev/null 2>&1; then
    lsof -nP -iTCP:"$1" -sTCP:LISTEN >/dev/null 2>&1
    return
  fi
  if command -v ss >/dev/null 2>&1; then
    case "$(ss -ltn "sport = :$1" 2>/dev/null)" in
      *LISTEN*) return 0 ;;
      *) return 1 ;;
    esac
  fi
  return 1
}

port_owner() {
  docker ps --filter "publish=$1" --format '{{.Names}}' 2>/dev/null | head -1
}

echo "docker"
if command -v docker >/dev/null 2>&1; then
  ok "docker present"
else
  bad "docker not found"
fi
if docker compose version >/dev/null 2>&1; then
  ok "compose v2 present"
else
  bad "docker compose v2 not available"
fi
if docker info >/dev/null 2>&1; then
  ok "daemon reachable"
else
  bad "docker daemon not reachable"
fi

echo "ports"
for p in 53 80 443; do
  if port_in_use "$p"; then
    owner="$(port_owner "$p")"
    if [ -n "$owner" ]; then
      ok "$p held by $owner"
    else
      warn "$p in use by another process (free it or change the port)"
    fi
  else
    ok "$p free"
  fi
done

echo "environment"
for s in $STACKS; do
  env="stacks/$s/.env"
  if [ ! -f "$env" ]; then
    bad "$env missing (run 'make init')"
    continue
  fi
  placeholders="$(grep -E '=(change|sk-change|openssl-rand-hex-32)$' "$env" \
    | cut -d= -f1 | tr '\n' ' ')"
  if [ -n "$placeholders" ]; then
    bad "$env still has placeholders: $placeholders"
  else
    ok "$env filled in"
  fi
  if grep -q 'example\.test' "$env"; then
    warn "$env still uses example.test"
  fi
done

echo "pki"
if [ -f stacks/pki/ca-site/CA.pem ]; then
  ok "stacks/pki/ca-site/CA.pem present"
else
  bad "stacks/pki/ca-site/CA.pem missing (export the root CA, docs/operations.md)"
fi

echo "network"
if docker network inspect "$NETWORK" >/dev/null 2>&1; then
  ok "$NETWORK present"
else
  bad "$NETWORK missing (run 'make network')"
fi

echo "authentik"
trusted="$(grep -h '^AUTHENTIK_TRUSTED_PROXY_CIDRS=' stacks/ops/.env 2>/dev/null | cut -d= -f2)"
subnet="$(docker network inspect "$NETWORK" --format '{{range .IPAM.Config}}{{.Subnet}}{{end}}' 2>/dev/null)"
if [ -z "$trusted" ]; then
  warn "AUTHENTIK_TRUSTED_PROXY_CIDRS not set in stacks/ops/.env"
elif [ -z "$subnet" ]; then
  warn "cannot read the subnet of $NETWORK (run 'make network')"
elif [ "$trusted" = "$subnet" ]; then
  ok "AUTHENTIK_TRUSTED_PROXY_CIDRS matches $subnet"
else
  warn "AUTHENTIK_TRUSTED_PROXY_CIDRS=$trusted but $NETWORK is $subnet"
fi

echo "dns"
domain="$(grep -h '^DOMAIN=' stacks/ops/.env 2>/dev/null | cut -d= -f2)"
if [ -z "$domain" ]; then
  warn "DOMAIN not set in stacks/ops/.env; skipping the DNS check"
elif command -v dig >/dev/null 2>&1; then
  answer="$(dig +short "$domain" 2>/dev/null | tail -1)"
  if [ "$answer" = "127.0.0.1" ]; then
    ok "$domain resolves to 127.0.0.1"
  else
    warn "$domain resolves to '${answer:-nothing}' (expected 127.0.0.1)"
  fi
else
  warn "dig not installed; skipping the DNS check"
fi

echo "openbao"
health="$(curl -s --max-time 3 http://127.0.0.1:8200/v1/sys/health 2>/dev/null)"
compact="$(printf '%s' "$health" | tr -d ' ')"
case "$compact" in
  *'"sealed":true'*)  warn "OpenBao is sealed (run scripts/pki-unseal.sh)" ;;
  *'"sealed":false'*) ok "OpenBao unsealed" ;;
  *'"sealed"'*)       warn "OpenBao answered an unexpected health payload" ;;
  *)                  warn "OpenBao not reachable (not started yet?)" ;;
esac

echo
if [ "$problems" -eq 0 ]; then
  echo "no blocking problems"
  exit 0
fi
echo "$problems blocking problem(s)"
exit 1
