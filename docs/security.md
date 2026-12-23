# Security

## What is exposed

Only 53, 80 and 443 are reachable from the LAN. Admin UIs (81, 5380, 2586,
4000, 8200, 9000) are bound to loopback, and so is Open WebUI on 8088 when you
run it on the host; everything else is reachable only through the proxy.

## Secrets

- `.env`, `dockerdata/`, `backups/` and the CA are gitignored.
- Unseal shares, root tokens and issuing tokens live outside the repo
  (`~/.secrets/...`, `chmod 600`).
- Backups contain secrets; keep them on encrypted storage and test restores.

## Before exposing the stack

- Change every default password and client secret.
- Rekey the OpenBao unseal shares and rotate the root token.
- Disable outbound update checks if you want an air-gapped lab.
- Keep the CA private key offline or in OpenBao; anyone with it can sign
  certificates for any domain on trusted devices.
- Review the NPMplus access lists and Authentik policies.

## Updates

Pin image tags, back up before upgrading, and read the upstream release notes.
