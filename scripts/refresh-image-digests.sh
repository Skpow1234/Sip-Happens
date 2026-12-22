#!/usr/bin/env bash
# Refresh digest pins in the service Containerfiles (linux/amd64).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CORE_FILE="$ROOT/services/core-api/Containerfile"
SSH_FILE="$ROOT/services/ssh-gateway/Containerfile"

if ! command -v podman >/dev/null 2>&1; then
  echo "podman is required" >&2
  exit 1
fi

python_bin() {
  local c
  for c in python python3; do
    if command -v "$c" >/dev/null 2>&1 && "$c" -c "import json" >/dev/null 2>&1; then
      command -v "$c"
      return 0
    fi
  done
  echo "python is required to parse podman manifest inspect output" >&2
  exit 1
}

digest_for() {
  local image="$1"
  local py
  py="$(python_bin)"
  # manifest inspect returns a list for multi-arch images.
  podman manifest inspect "$image" \
    | "$py" -c "import json,sys; m=json.load(sys.stdin); mans=m.get('manifests') or [];
print(next(x['digest'] for x in mans if x.get('platform',{}).get('architecture')=='amd64' and x.get('platform',{}).get('os')=='linux') if mans else m.get('digest',''))"
}

rewrite_from() {
  local file="$1"
  local image="$2"
  local digest="$3"
  local py
  py="$(python_bin)"
  "$py" - "$file" "$image" "$digest" <<'PY'
import pathlib, re, sys
path = pathlib.Path(sys.argv[1])
image = sys.argv[2]
digest = sys.argv[3]
text = path.read_text(encoding="utf-8")
pattern = re.compile(rf"^FROM {re.escape(image)}(?:@sha256:[0-9a-f]+)?", re.M)
new, n = pattern.subn(f"FROM {image}@{digest}", text, count=1)
if n != 1:
    raise SystemExit(f"did not find FROM {image} in {path}")
path.write_text(new, encoding="utf-8", newline="\n")
PY
}

go_image="mirror.gcr.io/library/golang:1.27"
runtime_image="gcr.io/distroless/static-debian12"

go_digest="$(digest_for "$go_image")"
distro_digest="$(digest_for "$runtime_image")"

if [[ -z "$go_digest" || -z "$distro_digest" ]]; then
  echo "failed to resolve image digests" >&2
  exit 1
fi

rewrite_from "$CORE_FILE" "$go_image" "$go_digest"
rewrite_from "$CORE_FILE" "$runtime_image" "$distro_digest"
rewrite_from "$SSH_FILE" "$go_image" "$go_digest"
rewrite_from "$SSH_FILE" "$runtime_image" "$distro_digest"

echo "Updated Containerfile digest pins:"
grep '^FROM ' "$CORE_FILE" "$SSH_FILE"
