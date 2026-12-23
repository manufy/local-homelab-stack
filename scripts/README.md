# Scripts

Prerequisites: `docker`, `openssl`, `curl`, `sqlite3`, `python3` and, for the
PKI scripts, the `bao` CLI (or `docker exec` into the container). For macOS
notifications, `terminal-notifier` (see `docs/platforms.md`).

| Script | Purpose |
|---|---|
| `init-env.py` | Create the `.env` files and generate their secrets |
| `doctor.sh` | Preflight: docker, ports, `.env`, CA, network, DNS, OpenBao |
| `fork-check.sh` | Report placeholders left after adapting the template |
| `authentik-backup.sh` | Postgres dump, media and `.env` |
| `npmplus-backup.sh` | SQLite, nginx config and TLS |
| `pki-backup.sh` | Raft snapshot, secrets and config |
| `pki-unseal.sh` | Unseal OpenBao after a restart |
| `pki-npm-sync.py` | Renew the wildcard and upload it to NPMplus |
| `openwebui-backup.sh` | `webui.db`, `config.json` and vector DB |
| `openwebui-status.sh` | Quick status of Open WebUI and Ollama |
| `openwebui-db.py` | Inspect the Open WebUI database |
| `openwebui-move-user.py` | Move a user between Open WebUI databases |
| `chroma-info.py` | Summarise the Open WebUI vector store |
| `ntfy-mac-notify.sh` | macOS notification bridge for ntfy |
| `ntfy-mac-notify-message.sh` | Render one ntfy message as a macOS notification |

## OS notes

- macOS: paths such as `~/Library/Logs` and `~/Library/Application Support` are
  used as-is.
- Linux: adjust those paths; `sqlite3` is resolved from `PATH`.
- Windows: run the scripts inside WSL2; native PowerShell is not supported.
