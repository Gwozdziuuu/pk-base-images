# pk-base-images

Base images for BlackBox and the SSO server, published to `quay.io/mrn_gwzodz/pk-*`.
Same layout as the GitLab `base-images` repo: one directory per image.

| Directory | Upstream (`version`) | Published as |
|---|---|---|
| `postgres` | `dhi.io/postgres:18-alpine3.23` | `pk-postgres:18-alpine3.23` |
| `traefik` | `dhi.io/traefik:3` | `pk-traefik:3` |
| `ubi10/openjdk-25` | `registry.access.redhat.com/ubi10/openjdk-25:1.24` | `pk-ubi10-openjdk-25:1.24` |
| `keycloak` | built: `keycloak/Dockerfile` (DHI Keycloak, slimmed, no shell), tag = `version` | `pk-keycloak:26.8.2-5` |
| `ubi10/openjdk-25-runtime` | `registry.access.redhat.com/ubi10/openjdk-25-runtime:1.24` | `pk-ubi10-openjdk-25-runtime:1.24` |

## Files in an image directory
- `version` - line 1 = upstream image. Changing it **copies** the image (all architectures, same digest, via `docker buildx imagetools`).
  It may pin a digest: `dhi.io/postgres:18-alpine3.23@sha256:...`.
- `Dockerfile` - own or patched image: **built** and pushed when anything in the directory changes.
- `postfix` - with a Dockerfile: tag = `<upstream tag>-<postfix>` (e.g. `v3.8.1-r1`); without it the tag is the
  whole `version` line (own image with its own version).

The quay repository is `pk-` + the directory path with `/` replaced by `-`; create it on quay before the first push.

## Workflow
1. Locally: change `version` / `Dockerfile`, build and test (`scripts/publish.sh` works locally too after
   `docker login quay.io`).
2. Push to `main` - `.github/workflows/publish.yml` publishes only the directories changed by the push.
   Nothing runs on a schedule and nothing is scanned in CI. One directory by hand: *Actions -> publish -> Run workflow*.

## Secrets (Settings -> Secrets and variables -> Actions)
- `QUAY_USERNAME`, `QUAY_PASSWORD` - quay robot account with write access to `pk-*`
- `DHI_USERNAME`, `DHI_TOKEN` - Docker account with access to dhi.io (only for `dhi.io/...` images)
