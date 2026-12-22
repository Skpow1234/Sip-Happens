#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
# shellcheck source=scripts/lib/compose.sh
source "$ROOT/scripts/lib/compose.sh"

COMPOSE_FILE="infra/compose.yaml"

echo "This will remove containers and volumes (DB data)."
echo "Press Ctrl+C to cancel, or wait 3 seconds..."
sleep 3

sip_compose -f "$COMPOSE_FILE" down -v

echo "Reset complete."
