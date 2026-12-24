# Roadmap and known gaps

What is missing, what is deliberate, and what would help most. This is a
reference template, not a product: there is no schedule.

## Known gaps

| Gap | Impact | Notes |
|---|---|---|
| Linux is partially tested | Low | Ubuntu 26.04 (aarch64): `make init`, `make config`, `make doctor`, and the dns, pki and ntfy stacks were run. The ops stack (Authentik) was not started. |
| Screenshots are upstream | Low | `docs/images/upstream/` shows each project's own UI, not this deployment. A capture of your own Kuma or proxy panel (with names blurred) is worth more than any paragraph. |
| First run is manual | Medium | `stacks/pki` has to issue the root CA before `stacks/ops` can mount it, so `make up` cannot bootstrap a fresh clone. `docs/walkthrough.md` covers the sequence. |
| Open WebUI helpers are macOS-only | Low | `scripts/openwebui-*` assume `~/Library/Application Support/open-webui` and `/usr/bin/sqlite3`. Open WebUI itself is optional and external. |
| No automated restore test | Low | `docs/backup-restore.md` documents the restore; nothing exercises it. |

## Deliberate

- **No support and no release cadence.** One tag (`v0.1.0`) and `main`.
- **No cloud, no telemetry.** The only outbound traffic is update checks
  (NPMplus checks GitHub hourly; disable it for an air-gapped lab).
- **Single host, single OpenBao node.** No Raft cluster, no HA.
- **Admin UIs on loopback.** Only 53/80/443 are reachable from the LAN.

## What would help most

1. A full Linux run-through, including the ops stack, so
   `docs/platforms.md` can say "Tested" without qualifiers.
2. A real screenshot of the running stack.

Pull requests for any of these are welcome; see `CONTRIBUTING.md`.
