# Decisions

## Local-first by default

Every component runs on one host and talks over the LAN. DNS, the CA, SSO and
notifications are local, so the stack keeps working offline once the images are
pulled. There is no cloud account, no telemetry and no vendor lock-in.

## NPMplus instead of Nginx Proxy Manager

NPM upstream has no SSO for its panel. NPMplus (a fork) adds OIDC login to the
UI, native `auth_request` support for Authentik and a hardened UI, while keeping
the host/certificate interface.

## Technitium DNS for internal DNS

The lab needs an authoritative zone for `*.example.test` and a resolver for the
rest. Technitium does both in one container, with a web console, wildcard
records and DoH/DoT/DoQ if needed. Keeping the zone local means names resolve
even when the upstream is down.

## OpenBao as the CA

The goal was an internal CA, with no Internet dependency, managed from a UI
(create, issue, revoke). OpenBao is the OSS fork of Vault (same UI and API),
supports the PKI engine and OIDC auth. The private key never leaves the
container.

## A single wildcard

One `*.example.test` certificate simplifies renewal: a script issues it and
uploads it to NPMplus; every host reuses it. Validity is 365 days because of the
practical limits on Apple platforms.

## OIDC everywhere

- Open WebUI, Dozzle and the NPM panel: native OIDC.
- Kuma and LiteLLM: `auth_request` (they have no SSO of their own; Kuma's local
  login is disabled and its port is not published).
- OpenBao: OIDC with an admin policy; `userpass` remains as a fallback.

## LiteLLM as the AI gateway

One OpenAI-compatible endpoint in front of multiple providers/models, with
per-key spend tracking and a single place to change models. It has no SSO of its
own, so it sits behind NPMplus `auth_request` and is never published directly.
It is optional: the compose file puts it behind the `ai` profile.

## ntfy as the notification transport

Kuma publishes to a topic and devices subscribe. On macOS, an agent subscribed
to the topic shows notifications in Notification Center through an app with its
own bundle (Terminal Notifier).

## Backups on the host

Each stack has its own script: a consistent dump of the database
(`.backup`/`pg_dump`), data and configuration, with rotation and `700`
permissions. The CA backup also includes the Raft snapshot and the unseal
shares: whoever has those owns the CA.

## Everything in `dockerdata/`

No named volumes: moving or copying a stack is copying its folder.
