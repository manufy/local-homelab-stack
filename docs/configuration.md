# Configuration

Each stack has its own `.env` (copy from `.env.example`). The variables below
are the ones referenced by the compose files; see each `.env.example` for the
full list and defaults.

## Common

| Variable | Used by | Purpose |
|---|---|---|
| `DOMAIN` | all | Internal domain (e.g. `example.test`) |
| `TZ` | ops, ntfy | Timezone (default `UTC`) |

## dns

| Variable | Purpose |
|---|---|
| `DNS_DOMAIN` | Zone served by Technitium (defaults to `DOMAIN`) |
| `TECHNITIUM_ADMIN_PASSWORD` | Admin password for the Technitium UI |
| `TECHNITIUM_UI_PORT` | Host port for the UI (loopback, default 5380) |

## ops

| Variable | Purpose |
|---|---|
| `NPM_ADMIN_EMAIL` / `NPM_ADMIN_PASSWORD` | First NPMplus admin |
| `NPM_ADMIN_PORT` | Panel port (loopback, default 81) |
| `NPM_COOKIE_SECRET` | Panel session secret (`openssl rand -hex 32`) |
| `NPM_CERT_NAME` | Certificate the renewal script updates (default `Wildcard example (OpenBao)`) |
| `NPM_OIDC_CLIENT_ID` / `NPM_OIDC_CLIENT_SECRET` | Authentik OIDC client for the panel |
| `DOZZLE_OIDC_CLIENT_ID` / `DOZZLE_OIDC_CLIENT_SECRET` | Authentik OIDC client for Dozzle |
| `AUTHENTIK_POSTGRES_PASSWORD` | Postgres password |
| `AUTHENTIK_SECRET_KEY` | Authentik secret key |
| `AUTHENTIK_BOOTSTRAP_PASSWORD` / `AUTHENTIK_BOOTSTRAP_EMAIL` | First Authentik admin |
| `AUTHENTIK_WEB__BASE_URL` | Public Authentik URL |
| `AUTHENTIK_TRUSTED_PROXY_CIDRS` | Proxy CIDRs Authentik trusts |
| `AUTHENTIK_PORT` | Authentik port (loopback, default 9000) |
| `LITELLM_PORT` | LiteLLM port (loopback, default 4000); profile `ai` |
| `LITELLM_MASTER_KEY` | LiteLLM master key; profile `ai` |
| `OPENROUTER_API_KEY` | Optional OpenRouter key; profile `ai` |

## ntfy

| Variable | Purpose |
|---|---|
| `NTFY_PORT` | Host port (loopback, default 2586) |

## pki

| Variable | Purpose |
|---|---|
| `DOMAIN` | Used in the OpenBao API address and the CA page |

## Open WebUI (external)

Open WebUI is not managed by these compose files, so it has no `.env` here. It
keeps its own configuration in its data directory (`webui.db` and
`config.json`); `scripts/openwebui-db.py` reads and writes those keys. Point it
at LiteLLM (`http://127.0.0.1:4000`) or at a local engine such as Ollama
(`:11434`) or LM Studio (`:1234`).
