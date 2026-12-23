# Backup and restore

## What is backed up

| Script | Contents |
|---|---|
| `scripts/npmplus-backup.sh` | SQLite database, nginx config and TLS |
| `scripts/authentik-backup.sh` | `pg_dump`, media and `.env` |
| `scripts/pki-backup.sh` | Raft snapshot, secrets and config |
| `scripts/openwebui-backup.sh` | `webui.db`, `config.json` and vector DB |

Backups go to `$HOME/dev/homelab/backups/<service>` by default, keep 14 copies
and use `700` permissions. CA backups contain the unseal share and the root
token: treat them as secrets.

## Restore

- **NPMplus**: restore its data directory and start the container.
- **Authentik**: `gunzip -c db.sql.gz | psql` into an empty database; restore
  `media/`.
- **OpenBao**: copy the `raft.snap`, run `bao operator raft snapshot restore`,
  restart and unseal.
- **Open WebUI**: restore `webui.db`, `config.json` and `vector_db/`.

## Test a restore

`make restore-test` checks the most recent backup of each service without
restoring it: sqlite `integrity_check`, `gzip -t`, `tar tzf` and the presence of
the key files (`raft.snap`, `secrets/unseal`, `env.bak`).

That is not a restore. For a real one, restore into a scratch host or VM, unseal
with the original shares and read a known secret. A backup you have never
restored is a hope, not a plan.

## Offsite

Copy the backup directory to encrypted storage outside the host. Without the
unseal share (or auto-unseal key) the OpenBao snapshot is useless.
