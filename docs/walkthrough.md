# Walkthrough

End-to-end setup, in order. The values in `monospace` are what this repo
expects; UI labels move between versions, the values do not.

## 0. Environment

```sh
make init DOMAIN=lab.home.arpa
```

That creates the four `.env` files and generates the passwords,
`NPM_COOKIE_SECRET`, `AUTHENTIK_SECRET_KEY` and `LITELLM_MASTER_KEY`. It prints
what is still yours to fill in:

| Variable | Where | Value |
|---|---|---|
| `DOMAIN`, `DNS_DOMAIN` | dns, ops, pki | your internal domain |
| `ADMIN_EMAIL`, `NPM_ADMIN_EMAIL`, `AUTHENTIK_BOOTSTRAP_EMAIL` | ops | your email |
| `LAN_CIDR` | ops | your LAN subnet |
| `AUTHENTIK_TRUSTED_PROXY_CIDRS` | ops | subnet of `ops-stack_default` |
| `NPM_OIDC_*`, `DOZZLE_OIDC_*`, `OPENBAO_OIDC_*` | ops, pki | from Authentik (step 5) |

The proxy subnet:

```sh
make network
docker network inspect ops-stack_default \
  --format '{{range .IPAM.Config}}{{.Subnet}}{{end}}'
```

## 1. DNS

```sh
cd stacks/dns && docker compose up -d
```

Open `http://127.0.0.1:5380`, log in with `TECHNITIUM_ADMIN_PASSWORD`, and create
a **primary zone** for `$DOMAIN` with one record:

| Name | Type | Value |
|---|---|---|
| `*` | A | `127.0.0.1` |

The wildcard covers every host. Add explicit records only to override one.
Then point the OS resolver at `127.0.0.1` (see `docs/platforms.md`).

Check it: `dig +short anything.$DOMAIN` must return `127.0.0.1`.

## 2. Internal CA

```sh
cd stacks/pki && docker compose up -d
docker exec -e BAO_ADDR=http://127.0.0.1:8200 pki-openbao \
  bao operator init -key-shares=3 -key-threshold=2
```

Store the three shares and the root token in `~/.secrets/pki/` (`chmod 600`),
then unseal with any two (`scripts/pki-unseal.sh` automates it).

Enable the PKI engine and create the root. The `bao` CLI is not installed on
the host, so define a helper that runs it inside the container:

```sh
export BAO_TOKEN=<root token>
bao() {
  docker exec -e BAO_ADDR=http://127.0.0.1:8200 -e BAO_TOKEN="$BAO_TOKEN" \
    pki-openbao bao "$@"
}
```

```sh
bao secrets enable -path=pki pki
bao secrets tune -max-lease-ttl=87600h pki
bao write pki/root/generate/internal common_name="Example Root CA" ttl=87600h
bao write pki/roles/server allowed_domains="$DOMAIN" allow_subdomains=true \
  allow_bare_domains=true allow_wildcard_certificates=true \
  max_ttl=8760h ttl=8760h key_type=rsa key_bits=2048
```

Export the root for trust and for the other stacks:

```sh
bao read -field=certificate pki/cert/ca > stacks/pki/ca-site/CA.pem
openssl x509 -in stacks/pki/ca-site/CA.pem -outform der \
  -out stacks/pki/ca-site/CA.der
openssl x509 -in stacks/pki/ca-site/CA.pem -noout -fingerprint -sha256
```

Paste that fingerprint into `stacks/pki/ca-site/index.html`, replacing
`<PASTE_FINGERPRINT_HERE>`.

`stacks/ops` mounts `CA.pem` at start, so it must exist before step 3.

`stacks/pki/config.hcl` sets `api_addr = "https://pki.example.test"`: change
`example.test` to your domain, because OpenBao uses it in OIDC redirects.

## 3. Proxy and the rest

```sh
make up          # dns, pki, ops, ntfy
make up-ai       # same, plus LiteLLM (profile "ai")
```

Panel: `http://127.0.0.1:81` with `NPM_ADMIN_EMAIL` / `NPM_ADMIN_PASSWORD`.

**Certificate.** SSL Certificates → Add → *Custom*: paste the `certificate` and
`private_key` from `bao write -format=json pki/issue/server ...`, or let
`scripts/pki-npm-sync.py` issue and upload it. Name it
`Wildcard example (OpenBao)` (or set `NPM_CERT_NAME` in `stacks/ops/.env`), or
the renewal script will not find it.

**Proxy hosts.** One per service, all with *Force SSL* and the wildcard
certificate:

| Host | Forward to | Notes |
|---|---|---|
| `npm.$DOMAIN` | `npmplus:81` | panel, OIDC |
| `auth.$DOMAIN` | `authentik-server:9000` | no forward-auth |
| `kuma.$DOMAIN` | `uptime-kuma:3001` | forward-auth |
| `dozzle.$DOMAIN` | `dozzle:8080` | OIDC |
| `litellm.$DOMAIN` | `litellm:4000` | forward-auth, profile `ai` |
| `pki.$DOMAIN` | `openbao:8200` | OIDC |
| `ca.$DOMAIN` | `ca-site:80` | public |
| `ntfy.$DOMAIN` | `ntfy:80` | no proxy auth |
| `openwebui.$DOMAIN` | `host.docker.internal:8088` | external, optional |
| `dns.$DOMAIN` | `host.docker.internal:5380` | external, optional |

`ntfy` and `pki` join `ops-stack_default`, so the proxy reaches them by name.
`openwebui` and `dns` run outside that network, hence `host.docker.internal`.

## 4. Authentik

Open `https://auth.$DOMAIN` and log in with `AUTHENTIK_BOOTSTRAP_EMAIL` /
`AUTHENTIK_BOOTSTRAP_PASSWORD`.

**OIDC clients.** For each row: Applications → Providers → Create →
*OAuth2/OpenID Provider*, client type **Confidential**, then an Application
bound to it.

| Provider | Redirect URI | Scopes | Goes to |
|---|---|---|---|
| `npmplus` | `https://npm.$DOMAIN/oauth2/callback` | `openid profile email` | `NPM_OIDC_*` |
| `dozzle-oidc` | `https://dozzle.$DOMAIN/oauth2/callback` | `openid profile email dozzle_roles` | `DOZZLE_OIDC_*` |
| `openbao` | `https://pki.$DOMAIN/ui/vault/auth/oidc/oidc/callback` | `openid profile email` | `OPENBAO_OIDC_*` |
| `webui` | `https://openwebui.$DOMAIN/oauth/oidc/callback` | `openid profile email` | Open WebUI settings |

The redirect URI is also shown in each app's own OIDC settings; if a login
fails with `invalid redirect_uri`, compare the two strings byte by byte.

**Dozzle roles.** Dozzle reads the `dozzle_roles` claim. Create a *Customisation
→ Property Mapping* of type *Scope* named `dozzle_roles` that returns the user's
groups, and add it to the `dozzle-oidc` provider's scopes.

**Forward-auth.** For Kuma and LiteLLM: Providers → Create → *Proxy Provider* →
**Forward auth (single application)**, external host `https://kuma.$DOMAIN`
(and `https://litellm.$DOMAIN`), then an Application for each. In NPMplus, enable
the Authentik auth-request on those hosts; the upstream is already set by
`AUTH_REQUEST_AUTHENTIK_UPSTREAM`.

**Wire the secrets.** Copy each client id/secret into the matching `.env` and
restart:

```sh
cd stacks/ops && docker compose up -d
```

## 5. Trust the CA

Open `https://ca.$DOMAIN` and install `CA.pem` (or `CA.der` /
`root-ca.mobileconfig`) on each device. Per-OS commands: `docs/platforms.md`.

## 6. Verify

- `https://kuma.$DOMAIN` shows the monitors; add one per service.
- `https://dozzle.$DOMAIN` lists containers; the login goes through Authentik.
- `https://ntfy.$DOMAIN` accepts a test message:
  `curl -d "hello" https://ntfy.$DOMAIN/kuma` (with a write token).
- `scripts/openwebui-status.sh` and `scripts/pki-npm-sync.py --force` for the
  optional pieces.

## Common failures

| Symptom | Cause |
|---|---|
| `invalid redirect_uri` | URI in Authentik ≠ URI the app sends |

Everything else (403 after login, 502, certificate warnings, DNS, sealed OpenBao,
port 53): `docs/troubleshooting.md`.
