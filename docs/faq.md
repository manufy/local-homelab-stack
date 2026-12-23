# FAQ

## Why NPMplus and not Traefik or Caddy?

NPMplus keeps the Nginx Proxy Manager host/certificate UI and adds OIDC and
`auth_request`. See `docs/decisions.md`.

## Why OpenBao and not Vault?

OpenBao is the OSS fork of Vault with the same UI/API, under open governance.

## Can I use Pi-hole or AdGuard instead of Technitium?

Yes, as long as `*.$DOMAIN` resolves to `127.0.0.1` and the host can resolve the
service names. The stack only needs an internal DNS server.

## Can I run it on Linux or Windows?

Linux works with minor changes; Windows is supported through WSL2. See
`docs/platforms.md`.

## Is it production-ready?

It is a reference template from a real homelab, not a product. There is no
support; review `docs/security.md` before exposing anything.

## Do I need the CA on every device?

Only on devices that must trust the internal HTTPS certificates. Install it from
`https://ca.$DOMAIN`.
