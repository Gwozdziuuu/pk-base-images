# pk-base-images

Base images used by BlackBox and the SSO server, published to `quay.io/mrn_gwzodz/pk-*`.

| Image | Source | Definition |
|---|---|---|
| `quay.io/mrn_gwzodz/pk-postgres:18-alpine3.23` | copy of `dhi.io/postgres:18-alpine3.23` (same digest) | `mirrors/pk-postgres.env` |

## How it works
`.github/workflows/mirror.yml` (daily at 03:00 UTC, on every change to `mirrors/`, or by hand):
1. resolves the upstream digest,
2. scans it with Trivy - a CRITICAL or HIGH vulnerability that has a fix stops the job and nothing is published,
3. copies it to quay with the same digest, as `<tag>` and `<tag>-<yyyymmdd>` (only when the digest changed).

Consumers pin the digest (`quay.io/mrn_gwzodz/pk-postgres@sha256:...`), not the tag.

## Adding an image
Add `mirrors/<quay repository>.env` with `SOURCE`, `TARGET`, `TAG`, and create the repository on quay.

## Secrets (Settings -> Secrets and variables -> Actions)
- `DHI_USERNAME`, `DHI_TOKEN` - Docker account with access to dhi.io
- `QUAY_USERNAME`, `QUAY_PASSWORD` - quay robot account with write access to the `pk-*` repositories
