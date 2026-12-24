# Changelog

All notable changes to this project are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project
adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.0] - 2026-12-24

### Added

- `docs/maintaining.md`: how the repository was published, the GitHub settings
  (description, topics, template, social preview) and the release process.
- `contrib/linux/ntfy-notify.sh`: Linux desktop notifications (`ntfy subscribe`
  and `notify-send`) for the `kuma` and `updates` topics.
- `docs/platforms.md`: Linux row aligned with the README (partially tested:
  dns, pki and ntfy) and the Linux notification bridge documented.

### Fixed

- `stacks/dns/.env.example` now defines `DOMAIN`, so `docker compose` no longer
  warns `The "DOMAIN" variable is not set` on every command.
- OpenBao could not start on native Linux (`permission denied` on
  `/openbao/data/vault.db`); `make dirs` fixes the bind mount ownership.

## [0.1.0] - 2026-12-24

### Added

- Initial public release: private DNS, internal CA, SSO, monitoring, logs,
  notifications and backups.
- `Makefile` (`bootstrap`, `network`, `config`, `lint`, `up`, `down`, `ps`,
  `logs`, `backup`) and `renovate.json` for dependency updates.
- `make init` / `scripts/init-env.py`: creates the `.env` files and generates
  the passwords, cookie secret, Authentik secret key and LiteLLM master key.
- `docs/walkthrough.md`: end-to-end setup (DNS, CA, proxy hosts, Authentik).
- `docs/roadmap.md`: known gaps (Linux untested, upstream screenshots, CI
  versions) and what is deliberate.
- `make doctor` / `scripts/doctor.sh`: preflight for docker, ports, `.env`
  placeholders, `CA.pem`, the shared network, DNS and OpenBao's seal state.
- `.gitattributes`: LF everywhere, images marked binary.
- `contrib/`: launchd plists and systemd units for backups, renewal, unsealing
  and the macOS ntfy bridge.
- `make restore-test` / `scripts/restore-test.sh`: checks the latest backup of
  each service (sqlite integrity, gzip, tar, key files).
- `make unseal` and `make renew` shortcuts.
- `.editorconfig`.
- `README.es.md`: Spanish translation of the front page, with a language
  switcher in both READMEs.
- `.github/workflows/release.yml`: creates the GitHub Release from the matching
  `CHANGELOG.md` section when a `v*` tag is pushed.
- `docs/images/social-preview.png` (1280×640), ready to upload as the repo's
  social preview.
- `.github/PULL_REQUEST_TEMPLATE.md` and an issue contact link for security
  reports.
- A quick start block and a one-line summary at the top of both READMEs.
- `make dirs` / `scripts/prepare-dirs.sh`: creates the `dockerdata/`
  directories and fixes their ownership on Linux (OpenBao runs as uid 100).
- `docs/fork-checklist.md` and `make fork-check`: every placeholder to replace
  when adapting the template, and a check for the ones still left.
- `make doctor` now compares `AUTHENTIK_TRUSTED_PROXY_CIDRS` with the real
  subnet of `ops-stack_default`.
- GitHub Actions workflow (`.github/workflows/ci.yml`): `docker compose config`
  for every stack, `shellcheck`, `markdownlint` and a `gitleaks` scan.

### Changed

- Every image is pinned to a tested tag instead of `latest`
  (see `docs/upgrade.md`).
- Open WebUI is documented as an optional external component: it runs on the
  host and is not part of the compose files.
- OpenBao initialisation in `docs/operations.md` uses 3 shares / threshold 2.
- LiteLLM is optional: it carries `profiles: ["ai"]` (`make up-ai`).
- The ntfy container joins the external `ops-stack_default` network so the
  proxy reaches it as `ntfy:80`.
- `stacks/ops/config.yaml` ships generic model ids instead of one machine's
  list; LiteLLM gets `host.docker.internal:host-gateway`.
- `stacks/pki/config.hcl` documents that `api_addr` carries your domain.
- `renovate.json` pins GitHub Actions by digest.
- Every container rotates its logs (`json-file`, 10 MB × 3).
- The walkthrough's failure table moved to `docs/troubleshooting.md`, which now
  covers the Authentik 403 and `host.docker.internal`.
- `sqlite3` is resolved from `PATH` in the backup scripts and the Open WebUI
  helpers instead of `/usr/bin/sqlite3`; their output is in English.
- The Dozzle screenshot is now a capture of this deployment
  (`docs/images/dozzle-own.png`); the upstream `dozzle.png` was removed.
- CI is pinned: `shellcheck` (version + SHA-256 of the release archive),
  `markdownlint-cli2` and the actions by commit SHA, with `concurrency`,
  `timeout-minutes` and `persist-credentials: false`.

### Fixed

- `docs/operations.md` and `docs/walkthrough.md` show how to run `bao` without
  installing the CLI on the host (a `docker exec` helper), and operations.md now
  enables and tunes the PKI engine before using it.
- `terminal-notifier` is documented as a prerequisite for macOS notifications
  (`docs/platforms.md`, `scripts/README.md`).
- `scripts/pki-unseal.sh` hardcoded `/usr/local/bin/docker`, wrote its log to a
  macOS-only path and lost the failure message (the redirect order sent it to
  stderr instead of the log).
- `stacks/ntfy/server.yml` documents that `base-url` carries your domain.
- `docs/security.md` lists the OpenBao (8200) and Open WebUI (8088) loopback
  ports.
- `scripts/pki-npm-sync.py` reloaded a container that does not exist
  (`ops-stack-npm-1` instead of `npmplus`), issued the certificate for a
  hardcoded `example.test`, and required a certificate name it never
  documented (now `NPM_CERT_NAME`).

[Unreleased]: https://github.com/manufy/local-homelab-stack/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/manufy/local-homelab-stack/releases/tag/v0.1.0
