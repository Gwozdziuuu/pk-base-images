#!/usr/bin/env bash
# Publishes one image directory to quay.io/mrn_gwzodz/pk-<dir with / replaced by ->.
#   publish.sh <dir> proxy  - copy the image named in <dir>/version (line 1) to pk-<name>:<its tag>
#   publish.sh <dir> build  - docker build <dir> and push it:
#                               with <dir>/postfix: tag = <tag from version>-<postfix>  (patched upstream)
#                               without:            tag = version line 1                (own image)
# A version line may pin a digest: dhi.io/postgres:18-alpine3.23@sha256:... - then exactly that is copied.
set -euo pipefail
dir=${1:?dir}; mode=${2:?proxy|build}
ns=${QUAY_NAMESPACE:-quay.io/mrn_gwzodz}
repo="$ns/pk-${dir//\//-}"
line=$(head -n 1 "$dir/version" | tr -d '[:space:]')
ref=${line%@*}                        # without digest
tag=${ref##*:}
case "$mode" in
  proxy)
    src="docker://$line"
    if [[ "$line" == *@sha256:* ]]; then src="docker://${ref%:*}@${line#*@}"; fi
    skopeo copy --all --preserve-digests "$src" "docker://$repo:$tag"
    echo "proxy: $line -> $repo:$tag"
    ;;
  build)
    if [[ -f "$dir/postfix" ]]; then dest="$repo:$tag-$(tr -d '[:space:]' < "$dir/postfix")"; else dest="$repo:$line"; fi
    docker build --pull --no-cache -t "$dest" "$dir"
    docker push "$dest"
    echo "build: $dir -> $dest"
    ;;
  *) echo "unknown mode $mode" >&2; exit 2 ;;
esac
