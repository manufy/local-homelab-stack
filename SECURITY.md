# Security policy

## Scope

This is a reference template for a local homelab. It is not a product and there
is no support.

## Supported versions

This is a template, not a released product. Use the latest commit on `main`.

## Reporting a vulnerability

Do not open a public issue for a security problem. Use GitHub Security
Advisories (Security → Advisories → Report a vulnerability) or contact the
maintainer privately.

Please include the affected component, the version, and a minimal reproduction.

## What to expect

- Acknowledgement within 7 days.
- An assessment and a fix or mitigation in the repository when feasible.
- Credit in the changelog if you want it.

## Out of scope

- Misconfiguration of your own deployment (weak passwords, exposed ports,
  a trusted CA installed on a shared device).
- Vulnerabilities in the upstream projects: report them to the project itself
  (Authentik, OpenBao, NPMplus, Technitium, ntfy, Dozzle, Kuma, LiteLLM).
- Anything that requires an attacker to already have root or access to the
  Docker socket.

## Hardening

See `docs/security.md` for the exposure model, secrets handling and the
checklist before exposing the stack.
