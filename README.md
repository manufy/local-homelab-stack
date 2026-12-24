<p align="center">
  <img src="docs/images/logo-horizontal.png" width="720" alt="local-homelab-stack">
</p>

# local-homelab-stack

<p align="center">
  <strong>English</strong> · <a href="README.es.md">Español</a>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-blue.svg"
    alt="License: Apache 2.0"></a>
  <img src="https://img.shields.io/badge/platform-macOS%20%7C%20Linux%20%7C%20WSL2-lightgrey.svg"
    alt="Platforms: macOS, Linux, WSL2">
  <img src="https://img.shields.io/badge/docker-compose-2496ED?logo=docker&logoColor=white"
    alt="Docker Compose">
  <a href="https://github.com/manufy/local-homelab-stack/actions/workflows/ci.yml">
    <img src="https://github.com/manufy/local-homelab-stack/actions/workflows/ci.yml/badge.svg"
      alt="CI"></a>
</p>

A self-contained local stack for a Mac (tested on Apple Silicon): private DNS,
HTTPS with an internal CA, SSO across every service, monitoring with
notifications, automated backups and a proxy panel with OIDC.

Four compose stacks, one wildcard certificate, one login, no cloud account.

```sh
git clone https://github.com/manufy/local-homelab-stack.git
cd local-homelab-stack
make init DOMAIN=lab.home.arpa   # .env files + generated secrets
make doctor                      # docker, ports, CA, network, DNS
```

It comes from a real homelab and is published as a **reference template**. It
is not a product and there is no support.

**Status:** reference template, last tested on macOS (Apple Silicon) with Docker Compose v2.

## Table of contents

- [Why this is useful](#why-this-is-useful)
- [Screenshots](#screenshots)
- [Architecture](#architecture)
- [Services](#services)
- [Ports](#ports)
- [Requirements](#requirements)
- [Platform support](#platform-support)
- [Getting started](#getting-started)
- [Operations](#operations)
- [Documentation](#documentation)
- [Contributing](#contributing)
- [Security](#security)
- [License](#license)
- [Notes](#notes)

## Why this is useful

- **Local by default**: DNS, TLS, SSO, monitoring, logs, notifications and
  backups run on one machine. No cloud account and no data leaves your LAN; a
  few components make outbound update checks (e.g. NPMplus checks GitHub
  hourly), which you can disable for an air-gapped lab.
- **Private by default**: an internal CA issues a single wildcard certificate,
  and only 80/443/53 are reachable from the LAN; every other service is
  reachable only through the proxy.
- **One login for everything**: OIDC in the apps that support it and
  forward-auth for the ones that do not, so you sign in once.
- **Works offline**: once the images are pulled, the stack keeps running without
  internet access; upstream access is only needed for updates.
- **Boring operations**: consistent backups with rotation, automatic certificate
  renewal, and health checks that notify you.
- **Easy to reason about and move**: every service keeps its data in
  `dockerdata/`, scripts are plain shell/Python, and there is no vendor lock-in.

![Architecture](docs/images/architecture.svg)

![Authentication flow](docs/images/auth-flow.svg)

## Screenshots

The Dozzle capture is from this deployment; the rest are the upstream projects'
own demos. Image sources and licenses: [`CREDITS.md`](CREDITS.md).

| Component | Screenshot |
|---|---|
| [Dozzle](https://github.com/amir20/dozzle) (logs) — this deployment | ![Dozzle](docs/images/dozzle-own.png) |
| [NPMplus](https://github.com/ZoeyVid/NPMplus) (proxy) | ![NPMplus](docs/images/upstream/npmplus-dashboard.png) |
| [Authentik](https://github.com/goauthentik/authentik) (SSO) | ![Authentik](docs/images/upstream/authentik-apps.jpg) |
| [Uptime Kuma](https://github.com/louislam/uptime-kuma) (monitoring) | ![Uptime Kuma](docs/images/upstream/kuma-dashboard.jpg) |
| [LiteLLM](https://github.com/BerriAI/litellm) (AI gateway) | ![LiteLLM](docs/images/upstream/litellm-dashboard.png) |
| [ntfy](https://github.com/binwiederhier/ntfy) (notifications) | ![ntfy](docs/images/upstream/ntfy-web.png) |
| [OpenBao](https://github.com/openbao/openbao) (CA/secrets) | ![OpenBao](docs/images/upstream/openbao-ui.png) |
| [Technitium DNS](https://github.com/TechnitiumSoftware/DnsServer) | ![Technitium DNS](docs/images/upstream/technitium-dashboard.png) |
| [Open WebUI](https://github.com/open-webui/open-webui) (chat) | ![Open WebUI](docs/images/upstream/openwebui.png) |

## Architecture

| Stack | Contents |
|---|---|
| `stacks/dns` | [Technitium](https://github.com/TechnitiumSoftware/DnsServer): internal zone and wildcard to `127.0.0.1` |
| `stacks/ops` | [NPMplus](https://github.com/ZoeyVid/NPMplus), [Authentik](https://github.com/goauthentik/authentik) (server/worker/postgres/redis), [Kuma](https://github.com/louislam/uptime-kuma), [Dozzle](https://github.com/amir20/dozzle), [LiteLLM](https://github.com/BerriAI/litellm) (profile `ai`) |
| `stacks/pki` | [OpenBao](https://github.com/openbao/openbao) (internal CA + UI) and the trust page |
| `stacks/ntfy` | [ntfy](https://github.com/binwiederhier/ntfy) push notification server |
| *external* | [Open WebUI](https://github.com/open-webui/open-webui) (optional): runs on the host, not in these compose files |

## Services

Adjust the subdomains to your zone; the auth column is what the stack configures.

| URL | Service | Auth |
|---|---|---|
| `npm.$DOMAIN` | NPMplus panel | OIDC |
| `auth.$DOMAIN` | Authentik | local |
| `kuma.$DOMAIN` | Uptime Kuma | forward-auth |
| `dozzle.$DOMAIN` | Dozzle | OIDC |
| `litellm.$DOMAIN` | LiteLLM (profile `ai`) | forward-auth |
| `openwebui.$DOMAIN` | Open WebUI (external, optional) | OIDC |
| `pki.$DOMAIN` | OpenBao | OIDC |
| `ca.$DOMAIN` | CA trust page | public |
| `ntfy.$DOMAIN` | ntfy | — |
| `dns.$DOMAIN` | Technitium | local |

Open WebUI is **not** part of the compose files: it runs on the host (the
native app or your own container) on `127.0.0.1:8088`, and the proxy forwards
`openwebui.$DOMAIN` to it. The `scripts/openwebui-*` helpers target the native
macOS app; drop them if you do not use it.

## Ports

| Port | Service | Scope |
|---|---|---|
| 53/tcp+udp | Technitium | LAN |
| 80/443 | NPMplus | LAN |
| 81 | NPMplus panel | loopback |
| 5380 | Technitium UI | loopback |
| 2586 | ntfy | loopback |
| 4000 | LiteLLM | loopback |
| 9000 | Authentik | loopback |
| 8088 | Open WebUI (external, optional) | loopback |
| — | Kuma, Dozzle, OpenBao | proxy only |

## Requirements

- Docker with Compose v2 (OrbStack or Docker Desktop on macOS, Docker Engine on
  Linux, Docker Desktop + WSL2 on Windows).
- An internal domain (here `example.test`) served by your own DNS.
- Ports 80/443/53 free on the host.
- `openssl`, `curl`, `sqlite3` and `python3` for the scripts.

## Platform support

| Platform | Status | Notes |
|---|---|---|
| macOS (Apple Silicon) | Tested | OrbStack or Docker Desktop |
| Linux | Partially tested | Ubuntu 26.04: dns, pki and ntfy verified; see `docs/platforms.md` |
| Windows | Via WSL2 | Run the stack inside WSL2; native PowerShell is not supported |

See [`docs/platforms.md`](docs/platforms.md) for DNS, CA trust, backups and port
conflicts per OS.

## Getting started

Shortcut: `make init` (creates the `.env` files and generates the secrets) and,
once the CA exists, `make up` (starts the stacks in order). `make help` lists
every target. The first run still needs the manual sequence below, because
`stacks/pki` has to issue the root CA before `stacks/ops` can mount it.
`docs/walkthrough.md` goes through the whole thing step by step.

1. `make init DOMAIN=lab.home.arpa` creates the four `.env` files and generates
   the passwords, `NPM_COOKIE_SECRET`, `AUTHENTIK_SECRET_KEY` and
   `LITELLM_MASTER_KEY`. Fill in what only you can provide: emails, `LAN_CIDR`,
   `AUTHENTIK_TRUSTED_PROXY_CIDRS` and, later, the OIDC client ids/secrets from
   Authentik.
2. Start DNS: `cd stacks/dns && docker compose up -d`, then create the zone with
   one A record per service plus a `*` wildcard to `127.0.0.1`.
3. Start `stacks/pki`: OpenBao comes up sealed. Initialise it
   (`bao operator init`), store the unseal shares and unseal. Create the root CA
   and the issuing role, then export the public CA to
   `stacks/pki/ca-site/CA.pem` (the trust page serves it and the other stacks
   mount it). See `docs/operations.md`.
4. Start `stacks/ops` and `stacks/ntfy` (`make up` runs the whole sequence once
   the CA exists; `make up-ai` also starts LiteLLM, which lives behind the
   optional `ai` profile).
5. Issue the `*.$DOMAIN` certificate in OpenBao, upload it to NPMplus as a
   custom certificate and enable it on every host (force SSL).
6. Install the root CA on your devices from the `ca.$DOMAIN` page.
7. In Authentik, create the OIDC clients (`npmplus`, `dozzle-oidc`, `openbao`)
   and, optionally, a proxy provider with forward-auth for Kuma and LiteLLM. If
   you run Open WebUI, add a `webui` OIDC client for it too.
8. Install the schedulers from `contrib/` (launchd on macOS, systemd timers on
   Linux) for backups, renewal and unsealing.

## Operations

Paths follow the layout in Notes.

| Task | Command |
|---|---|
| Create the `.env` files and secrets | `make init` |
| Check the environment before starting | `make doctor` |
| Check the placeholders after adapting it | `make fork-check` |
| Back up everything | `make backup` |
| Verify the latest backup | `make restore-test` |
| Unseal OpenBao after a reboot | `make unseal` |
| Renew the wildcard and upload it to NPMplus | `make renew` |
| Update a stack | `cd stacks/<name> && docker compose pull && docker compose up -d` |
| Validate the compose files | `make config` |
| Lint scripts and docs | `make lint` |
| Schedule backups and renewal | `contrib/` (launchd or systemd) |

## Documentation

- `docs/architecture.md`: components, network and request flow.
- `docs/decisions.md`: why NPMplus, OpenBao, OIDC everywhere, ntfy.
- `docs/operations.md`: CA, issuing/renewal, backups, restore, rotation.
- `docs/walkthrough.md`: end-to-end setup, step by step.
- `docs/platforms.md`: macOS, Linux and Windows/WSL2 notes.
- `docs/troubleshooting.md`: common failures and fixes.
- `docs/security.md`: exposure, secrets and hardening.
- `docs/configuration.md`: environment variables per stack.
- `docs/backup-restore.md`: what is backed up and how to restore it.
- `docs/upgrade.md`: updating images and rolling back.
- `docs/roadmap.md`: known gaps and what would help most.
- `docs/maintaining.md`: how it was published, GitHub settings and how to release.
- `docs/fork-checklist.md`: every placeholder to replace when adapting it.
- `docs/faq.md`: common questions.
- `scripts/README.md`: what each script does and its prerequisites.
- `contrib/README.md`: launchd and systemd units for backups and renewal.
- `Makefile`: compose shortcuts (`make help`).
- `renovate.json`: how image updates are proposed.
- `.github/workflows/ci.yml`: compose validation and secret scanning.
- `CHANGELOG.md`: release history.
- `CONTRIBUTING.md`: conventions and how to adapt the template.
- `SECURITY.md`: how to report a vulnerability.
- `CREDITS.md`: origin and license of the screenshots.

## Contributing

This is a reference template, not a product. If you adapt it, see
[`CONTRIBUTING.md`](CONTRIBUTING.md) for the conventions and the pieces to
change. Security issues: see [`SECURITY.md`](SECURITY.md).

## Security

The stack is local-first: only 53/80/443 are reachable from the LAN and admin
UIs are bound to loopback. See [`docs/security.md`](docs/security.md) for the
exposure model and [`SECURITY.md`](SECURITY.md) to report a vulnerability.

## License

The code and documentation in this repository are licensed under the Apache
License 2.0 (see [`LICENSE`](LICENSE)). Third-party screenshots and logos keep
their own licenses (see [`CREDITS.md`](CREDITS.md)).

## Notes

- This repo contains **no** secrets or certificates. `.env`, `dockerdata/`,
  `backups/` and the CA are excluded by `.gitignore`.
- Image tags are pinned to the versions last tested here; bump them with
  `renovate.json` or by hand (see `docs/upgrade.md`).
- Open WebUI is optional and external to the compose files; the rest of the
  stack works without it.
- Scripts assume `$HOME/dev/stacks` and `$HOME/dev/homelab`; adjust them if you
  use another layout.
- macOS: backup agents run under `launchd`; on Linux use cron or systemd timers.
