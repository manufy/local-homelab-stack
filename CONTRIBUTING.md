# Contributing

This repository is a reference template, not a product. There is no support,
but issues and pull requests that improve the template are welcome.

## Adapting it

1. Copy the repo and change `DOMAIN` in each `.env`.
2. Replace `example.test` in the docs and scripts.
3. Review `docs/platforms.md` for your OS.
4. Read `docs/security.md` before exposing anything.

## Conventions

- Shell scripts: POSIX `sh` or `bash`, `set -eu`, no hardcoded secrets.
- Python: standard library only, `pathlib`, no third-party dependencies.
- Docs: English. `README.es.md` is a translation of the README; keep both in
  sync when you change the front page.
- Secrets: never commit `.env`, `dockerdata/`, `backups/` or the CA.
- Images: pin a tag, never `latest`; `renovate.json` proposes the bumps.

## Checks

```sh
make config   # docker compose config -q for every stack
make lint     # shellcheck + markdownlint, if installed
```

Both run without starting anything. `make config` needs the `.env` files
(`make bootstrap` creates them from the examples).

## Reporting

- Bugs and ideas: open an issue.
- Security issues: see `SECURITY.md`.
