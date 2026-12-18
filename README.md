# pk-base-images

Base images used by BlackBox and the SSO server, published to `quay.io/mrn_gwzodz/pk-*`.

| Image | Source | Definition |
|---|---|---|
| `quay.io/mrn_gwzodz/pk-postgres:18-alpine3.23` | copy of `dhi.io/postgres:18-alpine3.23` (same digest) | `mirrors/pk-postgres.env` |

## How it works
1. Locally: take the new upstream digest, check and test it (BlackBox `app/run-tests.sh` on that image).
2. Put the tested digest in `mirrors/<name>.env` (`DIGEST=sha256:...`) and push to `main`.
3. `.github/workflows/mirror.yml` runs only then (or by hand): it copies exactly that digest to quay,
   as `<tag>` and `<tag>-<yyyymmdd>`. Nothing runs on a schedule and nothing is scanned in CI.

Consumers pin the digest (`quay.io/mrn_gwzodz/pk-postgres@sha256:...`), not the tag.

## Adding an image
Add `mirrors/<quay repository>.env` with `SOURCE`, `DIGEST`, `TARGET`, `TAG`, and create the repository on quay.

## Secrets (Settings -> Secrets and variables -> Actions)
- `DHI_USERNAME`, `DHI_TOKEN` - Docker account with access to dhi.io
- `QUAY_USERNAME`, `QUAY_PASSWORD` - quay robot account with write access to the `pk-*` repositories
