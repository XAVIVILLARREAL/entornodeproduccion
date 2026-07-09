#!/bin/bash
# persistent-reasonix.sh
# Wrapper for ttyd: creates a persistent tmux session for reasonix.
# When the WebSocket disconnects (phone locked, laptop closed),
# tmux detaches the session but DOES NOT kill it.
# On reconnection, you re-attach to the same reasonix process with full state.
#
# Usage: ttyd ... persistent-reasonix.sh

SESSION_NAME="${REASONIX_SESSION:-reasonix-main}"
TMUX_SOCKET="/tmp/reasonix-tmux.sock"

# Kill any stale tmux server on our custom socket and clean up
tmux -S "$TMUX_SOCKET" kill-server 2>/dev/null || true
rm -f "$TMUX_SOCKET" 2>/dev/null || true

# Create persistent session if it doesn't exist (detached so it survives disconnect)
if ! tmux -S "$TMUX_SOCKET" has-session -t "$SESSION_NAME" 2>/dev/null; then
  # Run reasonix setup first if config missing
  if [ ! -f /root/.reasonix/config.toml ]; then
    echo "[persistent-reasonix] Running reasonix setup..." >&2
    reasonix setup </dev/null || echo "[persistent-reasonix] Warning: reasonix setup failed" >&2
  fi
  tmux -S "$TMUX_SOCKET" new-session -d -s "$SESSION_NAME" 'reasonix'
  echo "[persistent-reasonix] Created persistent tmux session '$SESSION_NAME'" >&2
fi

# Attach to existing session
# When ttyd sends SIGHUP on WebSocket close, only the client attach dies.
# The underlying tmux session stays alive with reasonix inside.
exec tmux -S "$TMUX_SOCKET" attach-session -t "$SESSION_NAME"
