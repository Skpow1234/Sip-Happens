#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
# shellcheck source=lib/compose.sh
source "$ROOT/scripts/lib/compose.sh"

COMPOSE_FILE="infra/compose.yaml"

echo "Stopping containers..."
sip_compose -f "$COMPOSE_FILE" down
