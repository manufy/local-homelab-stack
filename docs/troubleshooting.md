# Troubleshooting

## The browser does not trust the certificate

Install the root CA from `https://ca.$DOMAIN` on the device. On Linux:
`update-ca-certificates`; on Windows: `certutil -addstore -f Root CA.der`.

## Names do not resolve

- Check that the device uses Technitium as its DNS server.
- On macOS: `/etc/resolver/$DOMAIN` must point to `127.0.0.1`.
- On Linux: `resolvectl status` and the stub listener on port 53.
- `dig service.$DOMAIN` should return `127.0.0.1`.

## OpenBao is sealed after a restart

Run `scripts/pki-unseal.sh` or `bao operator unseal`. With Shamir, every restart
needs the unseal share.

## Authentik login loops or the outpost is down

Check `authentik-server` and `authentik-worker` logs, the OIDC client redirect
URI, and that NPMplus can reach `authentik-server:9000`.

## Authentik returns 403 after a successful login

The proxy's IP is outside `AUTHENTIK_TRUSTED_PROXY_CIDRS`. Set it to the subnet
of `ops-stack_default`:

```sh
docker network inspect ops-stack_default \
  --format '{{range .IPAM.Config}}{{.Subnet}}{{end}}'
```

## `host.docker.internal` does not resolve

Docker Desktop and OrbStack provide it; on Linux it has to be declared. The
services that need it already carry
`extra_hosts: host.docker.internal:host-gateway`.

## 502 from NPMplus

The upstream is down or the host/port is wrong. Check `docker compose ps` and
the NPMplus logs; verify the proxy host points to the right container/port.

## ntfy notifications do not arrive on macOS

The LaunchAgent must be running and subscribed to the `kuma` topic with a read
token. Check `~/Library/Logs` and `ntfy subscribe`.

## Port 53 is already in use

Stop the conflicting resolver (systemd-resolved stub, ICS) or bind Technitium
to a specific address.
