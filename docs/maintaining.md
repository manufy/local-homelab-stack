# Maintaining

How this repository was published, what is configured on GitHub, and how to cut
a release. Written down so it does not live only in someone's head.

## How it was published

```sh
gh repo create manufy/local-homelab-stack --public --source=. \
  --remote=origin --push \
  --description "macOS homelab reference stack: internal CA, Authentik SSO, NPMplus, backups"
git push origin --tags
```

The first push carried a single commit (`Initial import`) and the annotated tag
`v0.1.0`. Both workflows ran green on the first attempt.

## GitHub settings

| Setting | Value |
|---|---|
| Visibility | public |
| Template repository | yes (*Use this template* button) |
| Description | macOS homelab reference stack: internal CA, Authentik SSO, NPMplus, backups |
| Topics | `homelab`, `selfhosted`, `docker-compose`, `authentik`, `openbao`, `npmplus`, `technitium`, `internal-ca`, `macos`, `sso`, `backup`, `pki` |
| Social preview | **pending**: upload `docs/images/social-preview.png` (Settings → General) |
| Issues | **decision pending**: disable them for a zero-maintenance reference repo |

## Releasing

1. In `CHANGELOG.md`, move the entries from `## [Unreleased]` into a new
   `## [x.y.z] - YYYY-MM-DD` section and leave `Unreleased` empty.
2. Commit and push to `main`.
3. Tag and push the tag:

   ```sh
   git tag -a vX.Y.Z -m "vX.Y.Z: <one line>"
   git push origin main --tags
   ```

4. `.github/workflows/release.yml` creates the GitHub Release from the matching
   `CHANGELOG.md` section. If the section is missing, the job fails with
   `no CHANGELOG section for X.Y.Z` instead of publishing empty notes.

Nothing else is needed: no manual release, no assets.

## History

The repository was published as a single commit. Do **not** rewrite it now
(`git commit --amend`, `rebase`, force-push): the tag and the release point at
it. From here on, normal commits.

## Updating images

`renovate.json` opens one PR per group of container images; major upgrades need
manual approval. After merging, `docker compose pull && docker compose up -d`
per stack, then check Kuma and Dozzle.

## Checks before pushing

```sh
make config        # compose files
make lint          # shellcheck + markdownlint
make fork-check    # placeholders (expected to report the template ones)
gitleaks detect    # history
```

CI runs the first two plus `gitleaks` on every push and pull request.

## Still pending

- Social preview image (manual, no API).
- Decide whether to disable Issues.
- Linux run-through, so `docs/platforms.md` can say "Tested".
- Screenshots of the remaining components from this deployment.
