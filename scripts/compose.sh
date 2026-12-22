#!/usr/bin/env bash
# Thin wrapper: bash scripts/compose.sh -f infra/compose.yaml …
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/lib/compose.sh
source "$ROOT/scripts/lib/compose.sh"
sip_compose "$@"
