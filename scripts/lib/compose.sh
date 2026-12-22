# shellcheck shell=bash
# Podman-only Compose helper. Source from repo scripts:
#   # shellcheck source=scripts/lib/compose.sh
#   source "$ROOT/scripts/lib/compose.sh"

sip_require_podman() {
  if ! command -v podman >/dev/null 2>&1; then
    echo "podman is required. Install Podman and start the machine: podman machine start" >&2
    exit 1
  fi
  if ! podman info >/dev/null 2>&1; then
    echo "Podman is installed but the engine is not reachable. Try: podman machine start" >&2
    exit 1
  fi
}

sip_podman_compose_bin() {
  if command -v podman-compose >/dev/null 2>&1; then
    command -v podman-compose
    return 0
  fi
  # Windows: pip --user install often lands outside Git Bash PATH.
  local pyver candidate
  for pyver in Python312 Python313 Python314 Python311; do
    candidate="${APPDATA:-}/Python/${pyver}/Scripts/podman-compose.exe"
    if [[ -x "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

sip_compose() {
  sip_require_podman
  local pc
  if pc="$(sip_podman_compose_bin)"; then
    "$pc" "$@"
    return
  fi
  if podman compose version >/dev/null 2>&1; then
    podman compose "$@"
    return
  fi
  echo "Need podman-compose (pip install podman-compose) or a 'podman compose' provider." >&2
  exit 1
}
