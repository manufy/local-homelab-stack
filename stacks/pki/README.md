# pki stack

Internal CA with **OpenBao** (UI included) and the trust page.

| Container | Notes |
|---|---|
| `pki-openbao` | Raft, UI, 8200 on loopback; no public port |
| `pki-ca-site` | nginx serving `CA.pem`, `CA.der` and instructions |

- UI: `https://pki.<domain>` (OIDC against Authentik; `userpass` as fallback).
- Trust page: `https://ca.<domain>`.
- Secrets: unseal share, root token and an issuing token, kept out of the repo.

Create the CA and the wildcard as described in `docs/operations.md`; then copy
`CA.pem` into `stacks/pki/ca-site/` so the proxy and services can trust it.
