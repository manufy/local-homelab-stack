# Fork checklist

Everything that carries a placeholder. `make fork-check` reports the ones that
are still there.

## Handled by `make init`

`make init DOMAIN=lab.home.arpa` creates the four `.env` files, generates the
secrets and replaces `example.test` inside them. It does not touch anything
below.

## Replace by hand

| File | Placeholder | Replace with |
|---|---|---|
| `stacks/pki/config.hcl` | `https://pki.example.test` | `https://pki.<your domain>` (used in OIDC redirects) |
| `stacks/ntfy/server.yml` | `https://ntfy.example.test` | `https://ntfy.<your domain>` (used in the links ntfy sends) |
| `stacks/pki/ca-site/index.html` | `<PASTE_FINGERPRINT_HERE>` | the SHA-256 of your root CA |
| `stacks/ops/config.yaml` | `your-model-id` (×3) | the model ids of your engine |
| `contrib/launchd/*.plist` | `YOURUSER`, `com.example.homelab.*` | your user and your own label prefix |
| `contrib/systemd/*.service` | `YOURUSER` | your user |
| `scripts/ntfy-mac-notify-message.sh` | `~/Applications/homelab/Terminal Notifier.app` | where you keep the app |

## Values that must match your network

| Where | Variable | How to get it |
|---|---|---|
| `stacks/ops/.env` | `LAN_CIDR` | your LAN subnet |
| `stacks/ops/.env` | `AUTHENTIK_TRUSTED_PROXY_CIDRS` | `docker network inspect ops-stack_default --format '{{range .IPAM.Config}}{{.Subnet}}{{end}}'` |

`make doctor` checks both.

## Paths

The scripts assume `$HOME/dev/stacks` and `$HOME/dev/homelab`. If you clone
elsewhere, either keep that layout or edit the `HOME`-relative paths at the top
of each script (see `docs/platforms.md`).

## Certificate name

`scripts/pki-npm-sync.py` updates the NPMplus certificate whose name matches
`NPM_CERT_NAME` (default `Wildcard example (OpenBao)`). Create it with that name
or set the variable in `stacks/ops/.env`.

## After forking

```sh
make init DOMAIN=<your domain>
make fork-check
make doctor
make config
```
