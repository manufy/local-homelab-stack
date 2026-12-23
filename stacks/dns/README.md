# dns stack

Technitium DNS with the internal zone for the domain. One A record per service
and a `*` wildcard pointing to `127.0.0.1`, so every internal request ends at
the host proxy.

- UI: `http://127.0.0.1:${TECHNITIUM_UI_PORT}` (5380 by default).
- Data: `dockerdata/technitium`.
- On macOS, `/etc/resolver/<domain>` points `*.<domain>` to `127.0.0.1:53`.
