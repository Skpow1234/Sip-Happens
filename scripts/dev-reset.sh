#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
# shellcheck source=scripts/lib/compose.sh
source "$ROOT/scripts/lib/compose.sh"

COMPOSE_FILES="-f infra/compose.yaml -f infra/compose.dev.yaml"

echo "This will remove containers and volumes (DB data)."
echo "Press Ctrl+C to cancel, or wait 3 seconds..."
sleep 3

# shellcheck disable=SC2086
sip_compose $COMPOSE_FILES down -v

echo "Reset complete."
