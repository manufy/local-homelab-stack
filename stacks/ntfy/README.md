# ntfy stack

Push notification server for Kuma.

- Internal URL: `https://ntfy.<domain>` (no forward-auth: mobile apps cannot do
  web login). ntfy enforces its own auth: `deny-all`, users and tokens.
- Topic `kuma`; Kuma publishes with a write token and each device subscribes
  with a read token.
- Data and cache in `dockerdata/ntfy` (12 h).
- The container joins the external `ops-stack_default` network so the proxy
  reaches it as `ntfy:80`; create that network first (`make network`).
