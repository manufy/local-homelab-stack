# Operations

## Start OpenBao and unseal

OpenBao comes up sealed after every container restart.

```sh
docker exec -e BAO_ADDR=http://127.0.0.1:8200 pki-openbao bao operator init \
  -key-shares=3 -key-threshold=2     # first time only
docker exec -e BAO_ADDR=http://127.0.0.1:8200 pki-openbao bao operator unseal <share-1>
docker exec -e BAO_ADDR=http://127.0.0.1:8200 pki-openbao bao operator unseal <share-2>
```

Keep the unseal shares outside the repo (`chmod 600`), in separate places, and
automate unsealing with a script and an agent if the machine is single-user.
For a single-user lab `-key-shares=1 -key-threshold=1` is acceptable, but then
that one share is the whole key: treat it like the root token.

## CA and issuing

The `bao` CLI is not installed on the host: run it inside the container.
Define a helper in your shell first:

```sh
export BAO_TOKEN=<root token>
bao() {
  docker exec -e BAO_ADDR=http://127.0.0.1:8200 -e BAO_TOKEN="$BAO_TOKEN" \
    pki-openbao bao "$@"
}
```

Then:

```sh
# PKI engine (once)
bao secrets enable -path=pki pki
bao secrets tune -max-lease-ttl=87600h pki

# Root CA (10 years)
bao write pki/root/generate/internal common_name="Example Root CA" ttl=87600h
bao write pki/roles/server allowed_domains="example.test" allow_subdomains=true \
  allow_bare_domains=true allow_wildcard_certificates=true \
  max_ttl=8760h ttl=8760h key_type=rsa key_bits=2048

# Wildcard leaf
bao write -format=json pki/issue/server common_name="*.example.test" \
  alt_names="example.test" ttl=8760h
```

Upload `certificate` and `private_key` to NPMplus as a custom certificate and
assign it to the hosts (force SSL, HTTP/2).

## Renewal

`scripts/pki-npm-sync.py` issues the wildcard for `DOMAIN` (read from
`stacks/ops/.env`) and uploads it to NPMplus through the API; it only acts when
fewer than 30 days remain (`--force` to test). It reloads the `npmplus`
container and probes `https://ca.$DOMAIN` with the root CA.

It updates the certificate whose name matches `NPM_CERT_NAME` (default
`Wildcard example (OpenBao)`), so create it with that name or set the variable.
Schedule it with `contrib/launchd/com.example.homelab.pki-renew.plist` or
`contrib/systemd/homelab-pki-renew.timer`.

## Backups

| Script | What it stores |
|---|---|
| `npmplus-backup.sh` | consistent SQLite + nginx/TLS |
| `authentik-backup.sh` | `pg_dump`, media and `.env` |
| `pki-backup.sh` | Raft snapshot + secrets + config |
| `openwebui-backup.sh` | `webui.db`, `config.json` and vector DB |

Rotation keeps 14 copies with `700` permissions. CA backups contain the unseal share
and the root token: they never leave the private disk.

## Restore

- **NPMplus**: restore its data directory and start it.
- **Authentik**: `gunzip -c db.sql.gz | psql` into an empty database; restore
  media.
- **OpenBao**: copy the `raft.snap`, run
  `bao operator raft snapshot restore`, restart and unseal.

## Secret rotation

Change passwords and client secrets in Authentik, NPMplus, OpenBao and ntfy;
regenerating `COOKIE_SECRET` invalidates panel sessions. After rotating, restart
the affected services and log in again.
