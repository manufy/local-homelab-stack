# Upgrading

1. Back up the affected stack (`scripts/*-backup.sh`).
2. Read the upstream release notes for breaking changes.
3. Pull and recreate:

       cd stacks/<name>
       docker compose pull
       docker compose up -d

4. Check logs and health (`docker compose ps`, Kuma, Dozzle).

## Pinned versions

Every image is pinned to the version last tested here, so a `pull` never
changes behaviour by surprise:

| Image | Tag |
|---|---|
| `technitium/dns-server` | `15.6.2` |
| `binwiederhier/ntfy` | `v2.39.0` |
| `docker.io/zoeyvid/npmplus` | `2026-12-19-r1` |
| `ghcr.io/goauthentik/server` | `2026.11.1` |
| `postgres` | `16-alpine` |
| `redis` | `7-alpine` |
| `louislam/uptime-kuma` | `2` |
| `amir20/dozzle` | `v11.6.6` |
| `ghcr.io/berriai/litellm` | `v1.115.0` |
| `openbao/openbao` | `2.7.4` |
| `nginx` (CA page) | `1.30-alpine` |

Bump them deliberately: edit the tag, read the release notes, pull and
recreate. `renovate.json` opens a PR per update so you can review the diff
before merging. NPMplus uses date-based tags (`YYYY-MM-DD-rN`), so pin the
date, not `latest`.

## Rollback

Keep the previous image tag and the backup. Recreate the stack with the old tag
and restore the data if the upgrade changed the schema.

## Upgrading an existing deployment

If you already run this stack and pull a newer version of the template, three
things changed and need action:

- **ntfy joined `ops-stack_default`.** Recreate it so the proxy can reach it by
  name: `cd stacks/ntfy && docker compose up -d --force-recreate`.
- **LiteLLM is behind the `ai` profile.** `docker compose up -d` no longer
  starts it; use `docker compose --profile ai up -d` or `make up-ai`. A
  `docker compose down` followed by a plain `up -d` leaves it stopped.
- **The renewal script needs the certificate name.** `scripts/pki-npm-sync.py`
  updates the certificate whose `nice_name` matches `NPM_CERT_NAME` (default
  `Wildcard example (OpenBao)`). If yours is named differently, add
  `NPM_CERT_NAME=<name>` to `stacks/ops/.env`.
