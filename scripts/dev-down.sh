#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
# shellcheck source=scripts/lib/compose.sh
source "$ROOT/scripts/lib/compose.sh"

COMPOSE_FILES="-f infra/compose.yaml -f infra/compose.dev.yaml"

echo "Stopping containers..."
# shellcheck disable=SC2086
sip_compose $COMPOSE_FILES down
