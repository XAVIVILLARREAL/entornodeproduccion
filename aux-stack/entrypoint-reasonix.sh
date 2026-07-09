#!/bin/bash
# entrypoint-reasonix.sh
# Entrypoint for reasonix container.
# Runs reasonix serve for the browser web UI.
set -e

export LANG=C.utf8
export LC_ALL=C.utf8
export TERM=xterm-256color

mkdir -p /root/.reasonix

# Write DeepSeek API key if provided and not already configured
if [ -n "$DEEPSEEK_API_KEY" ] && [ ! -f /root/.reasonix/.env ]; then
  cat > /root/.reasonix/.env << EOF
DEEPSEEK_API_KEY=$DEEPSEEK_API_KEY
EOF
  chmod 600 /root/.reasonix/.env
fi

# Run reasonix setup if config missing (stdin from /dev/null to avoid interactive wizard hanging)
if [ ! -f /root/.reasonix/config.toml ]; then
  echo "[entrypoint] Running reasonix setup..."
  reasonix setup </dev/null || echo "[entrypoint] Warning: reasonix setup exited with code $?"
fi

# Determine workspace directory
WORKSPACE_DIR="${WORKSPACE_DIR:-/workspace}"
if [ -d "$WORKSPACE_DIR" ]; then
  cd "$WORKSPACE_DIR"
  echo "[entrypoint] Working directory: $WORKSPACE_DIR"
fi

echo "[entrypoint] Starting reasonix serve on port 7687 (browser UI)..."
echo "[entrypoint] Access via http://localhost:7687 or http://<server-ip>:7687"

# Start reasonix in serve mode (browser web UI)
exec reasonix serve \
  --addr "0.0.0.0:7687" \
  --auth "token" \
  --token "${REASONIX_MCP_TOKEN:-}" \
  --model "${REASONIX_MODEL:-deepseek-v4-flash}" \
  --approval yolo \
  --plan goal
