#!/usr/bin/env bash
# Refresh infra/images/base-images.env with current linux/amd64 digests for build bases.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$ROOT/infra/images/base-images.env"
mkdir -p "$(dirname "$OUT")"

if ! command -v podman >/dev/null 2>&1; then
  echo "podman is required" >&2
  exit 1
fi

digest_for() {
  local image="$1"
  # manifest inspect returns a list for multi-arch images.
  podman manifest inspect "$image" \
    | python -c "import json,sys; m=json.load(sys.stdin); mans=m.get('manifests') or [];
print(next(x['digest'] for x in mans if x.get('platform',{}).get('architecture')=='amd64' and x.get('platform',{}).get('os')=='linux') if mans else m.get('digest',''))"
}

go_digest="$(digest_for mirror.gcr.io/library/golang:1.25)"
distro_digest="$(digest_for gcr.io/distroless/static-debian12)"

if [[ -z "$go_digest" || -z "$distro_digest" ]]; then
  echo "failed to resolve image digests" >&2
  exit 1
fi

cat >"$OUT" <<EOF
# Pinned base image digests (linux/amd64). Refresh via scripts/refresh-image-digests.sh
# See docs/ops/image-security.md
GO_BUILD_IMAGE=mirror.gcr.io/library/golang:1.25@${go_digest}
RUNTIME_IMAGE=gcr.io/distroless/static-debian12@${distro_digest}
EOF

echo "Updated $OUT"
grep . "$OUT"
