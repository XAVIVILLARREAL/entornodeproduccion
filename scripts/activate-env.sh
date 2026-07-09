#!/bin/bash
# ─────────────────────────────────────────────────────
# Activate Docker Compose Environment
# ─────────────────────────────────────────────────────
# Creates .env.override with environment-specific
# variables (main vs worktree) so containers, networks,
# and ports don't collide between checkouts.
#
# Usage:
#   ./scripts/activate-env.sh main        # production-like
#   ./scripts/activate-env.sh worktree    # isolated ports
#
# Then start with:
#   docker compose --env-file .env --env-file .env.override up -d
# ─────────────────────────────────────────────────────

set -euo pipefail

ENV_TYPE="${1:-main}"

case "$ENV_TYPE" in
  main|m)
    cat > .env.override <<'OVERRIDE'
# ── Docker Compose Project ──
COMPOSE_PROJECT_NAME=erp-main

# ── Host Ports ──
ERP_APP_PORT=5010
CHROME_PORT=4444
CHROME_VNC_PORT=7900
CHROME_DEBUG_PORT=9222
MINIO_API_PORT=9000
MINIO_CONSOLE_PORT=9001
DEV_APP_PORT=5173

# ── MinIO CORS ──
MINIO_CORS_ORIGIN=http://localhost:5010,https://erp-local.xtremediagnostics.com
OVERRIDE
    echo "✅ MAIN environment activated"
    echo ""
    echo "   docker compose --env-file .env --env-file .env.override up -d"
    echo "   docker compose --env-file .env --env-file .env.override down"
    ;;

  worktree|w)
    cat > .env.override <<'OVERRIDE'
# ── Docker Compose Project ──
COMPOSE_PROJECT_NAME=erp-worktree

# ── Host Ports (offset to avoid collisions) ──
ERP_APP_PORT=5020
CHROME_PORT=4454
CHROME_VNC_PORT=7910
CHROME_DEBUG_PORT=9232
MINIO_API_PORT=9010
MINIO_CONSOLE_PORT=9011
DEV_APP_PORT=5183

# ── MinIO CORS ──
MINIO_CORS_ORIGIN=http://localhost:5020
OVERRIDE
    echo "✅ WORKTREE environment activated"
    echo ""
    echo "   docker compose --env-file .env --env-file .env.override up -d"
    echo "   docker compose --env-file .env --env-file .env.override down"
    ;;

  *)
    echo "Usage: $0 {main|worktree}"
    echo ""
    echo "   main     — default ports (5010, 4444, 9000…)"
    echo "   worktree — offset ports (5020, 4454, 9010…)"
    exit 1
    ;;
esac
