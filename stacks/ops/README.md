# ops stack

Proxy, SSO and operations:

| Service | Port | Notes |
|---|---|---|
| NPMplus | 80/443; panel on 81 loopback | custom certificates + OIDC in the UI |
| Authentik | 9000 | IdP, embedded outpost and forward-auth |
| Kuma | — | no local login; proxy only |
| Dozzle | — | container logs; OIDC |
| LiteLLM | 4000 | OpenAI-compatible API; profile `ai` |
| Open WebUI | 8088 (host) | **not** in this compose file; external, proxied |

Data in `dockerdata/{npmplus,authentik,uptime-kuma,dozzle}`. The wildcard
certificate is issued in `stacks/pki` and uploaded to the panel.

LiteLLM is optional: it carries `profiles: ["ai"]`, so `docker compose up -d`
skips it. Start it with `docker compose --profile ai up -d` (or `make up-ai`).
If you do not use it, drop the service and its Kuma monitor.

Open WebUI is optional and runs on the host (native app or its own container)
on `127.0.0.1:8088`; NPMplus forwards `openwebui.$DOMAIN` to it. Kuma reaches it
through the `openwebui.${DOMAIN}:host-gateway` entry.
