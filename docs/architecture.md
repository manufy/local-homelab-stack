# Architecture

## Network

- A single Docker host; every stack shares one external network
  (`ops-stack_default`) so the proxy can reach services by name.
- Services that do not need to be exposed (Kuma, Dozzle, OpenBao, the CA page)
  **publish no host ports**: they are reachable only through the proxy.
- Host ports in use: `53` (DNS), `80`/`443` (proxy), `81` (proxy panel,
  loopback only).
- Open WebUI is optional and runs **outside** Docker (native app on
  `127.0.0.1:8088`); the proxy forwards to it like any other host.

## Request flow

1. The device resolves `service.example.test` through Technitium → `127.0.0.1`.
2. NPMplus terminates TLS (wildcard certificate issued by OpenBao).
3. Depending on the host:
   - **Native OIDC** (Open WebUI, Dozzle, NPM panel): the service validates the
     token against Authentik.
   - **forward-auth** (Kuma, LiteLLM): NPMplus asks Authentik's outpost; without
     a session it redirects to the login page.
4. The service answers; logs are visible in Dozzle and availability in Kuma.

## Internal CA

- OpenBao holds the CA private key (Raft) and issues the wildcard.
- The public CA is served at `ca.example.test` (PEM and DER) with instructions.
- Trust is installed once per device.

## Data

Everything lives in `dockerdata/` inside each stack (no named volumes):
Authentik's Postgres/Redis, NPMplus SQLite and nginx config, Kuma SQLite,
OpenBao Raft and the ntfy cache.
