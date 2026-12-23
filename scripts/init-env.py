#!/usr/bin/env python3
"""Create the .env files from the examples and fill in generated secrets.

Usage:
    python3 scripts/init-env.py [--domain DOMAIN] [--force]

- Copies stacks/<name>/.env.example to .env when .env does not exist.
- Replaces placeholder values with random secrets for the keys that must be
  secret. A value that is not a placeholder is left alone unless --force.
- --domain replaces example.test in the values that carry a domain.
- Values only you can provide (OIDC client ids, emails, CIDRs) are left as-is
  and listed at the end.
"""
from __future__ import annotations

import argparse
import re
import secrets
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STACKS = ("dns", "pki", "ops", "ntfy")

PLACEHOLDERS = {"", "change", "openssl-rand-hex-32", "sk-change"}

SECRETS = {
    "NPM_ADMIN_PASSWORD": lambda: secrets.token_urlsafe(18),
    "NPM_COOKIE_SECRET": lambda: secrets.token_hex(32),
    "AUTHENTIK_SECRET_KEY": lambda: secrets.token_urlsafe(50),
    "AUTHENTIK_POSTGRES_PASSWORD": lambda: secrets.token_urlsafe(24),
    "AUTHENTIK_BOOTSTRAP_PASSWORD": lambda: secrets.token_urlsafe(18),
    "TECHNITIUM_ADMIN_PASSWORD": lambda: secrets.token_urlsafe(18),
    "LITELLM_MASTER_KEY": lambda: "sk-" + secrets.token_hex(24),
}

MANUAL = {
    "DOMAIN": "your internal domain (also DNS_DOMAIN)",
    "ADMIN_EMAIL": "your email",
    "NPM_ADMIN_EMAIL": "your email",
    "AUTHENTIK_BOOTSTRAP_EMAIL": "your email",
    "LAN_CIDR": "your LAN subnet",
    "AUTHENTIK_TRUSTED_PROXY_CIDRS": "subnet of ops-stack_default",
    "NPM_OIDC_CLIENT_ID": "from Authentik",
    "NPM_OIDC_CLIENT_SECRET": "from Authentik",
    "DOZZLE_OIDC_CLIENT_ID": "from Authentik",
    "DOZZLE_OIDC_CLIENT_SECRET": "from Authentik",
    "OPENBAO_OIDC_CLIENT_ID": "from Authentik",
    "OPENBAO_OIDC_CLIENT_SECRET": "from Authentik",
}


def rewrite(path: Path, domain: str | None, force: bool) -> list[str]:
    """Rewrite one .env file in place and return the keys it generated."""
    generated: list[str] = []
    out: list[str] = []
    for line in path.read_text().splitlines():
        stripped = line.lstrip()
        if stripped.startswith("#") or "=" not in line:
            out.append(line)
            continue
        key, _, value = line.partition("=")
        if key in SECRETS and (force or value in PLACEHOLDERS):
            value = SECRETS[key]()
            generated.append(key)
        if domain and "example.test" in value:
            value = value.replace("example.test", domain)
        out.append(f"{key}={value}")
    path.write_text("\n".join(out) + "\n")
    path.chmod(0o600)
    return generated


def main() -> int:
    ap = argparse.ArgumentParser(
        description="Create the .env files and generate their secrets.")
    ap.add_argument("--domain", help="replace example.test with this domain")
    ap.add_argument("--force", action="store_true",
                    help="regenerate secrets even when .env already exists")
    a = ap.parse_args()

    if a.domain and not re.fullmatch(r"[A-Za-z0-9.-]+", a.domain):
        sys.exit(f"invalid domain: {a.domain}")

    created: list[str] = []
    generated: dict[str, list[str]] = {}
    skipped: list[str] = []

    for name in STACKS:
        stack = ROOT / "stacks" / name
        example = stack / ".env.example"
        env = stack / ".env"
        if not example.exists():
            sys.exit(f"missing {example.relative_to(ROOT)}")
        if env.exists() and not a.force:
            skipped.append(name)
            continue
        if not env.exists():
            shutil.copyfile(example, env)
            created.append(name)
        keys = rewrite(env, a.domain, a.force)
        if keys:
            generated[name] = keys

    for name in created:
        print(f"create   stacks/{name}/.env")
    for name, keys in generated.items():
        print(f"generate stacks/{name}/.env: {', '.join(keys)}")
    for name in skipped:
        print(f"keep     stacks/{name}/.env (exists; --force to regenerate)")

    print("\nStill yours to fill in:")
    for key, why in MANUAL.items():
        print(f"  {key:<32} {why}")
    print("\nNext: docs/walkthrough.md (DNS, CA, proxy, Authentik).")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
