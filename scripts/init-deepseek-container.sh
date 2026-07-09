#!/bin/bash
# init-deepseek-container.sh
# Inicializa el contenedor deepseek con cron + cleanup automático
# Luego arranca ttyd con deepseek
set -e

if ! command -v cron &>/dev/null; then
  apt-get update -qq && apt-get install -y -qq cron 2>/dev/null
fi

CRON_JOB="0 * * * * /workspace/scripts/cleanup-tmux-sessions.sh 10"
EXISTING=$(crontab -l 2>/dev/null || true)
if ! echo "$EXISTING" | grep -q "cleanup-tmux-sessions"; then
  (echo "$EXISTING"; echo "$CRON_JOB") | crontab -
fi

service cron start 2>/dev/null || true
/workspace/scripts/cleanup-tmux-sessions.sh 10 2>/dev/null || true

if ! command -v tmux &>/dev/null; then
  apt-get install -y -qq tmux 2>/dev/null
fi

if ! pgrep -x cloudflared &>/dev/null; then
  CLOUDFLARED_BIN=/usr/local/bin/cloudflared
  if [ ! -f "$CLOUDFLARED_BIN" ]; then
    wget -qO "$CLOUDFLARED_BIN" https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 2>/dev/null
    chmod +x "$CLOUDFLARED_BIN"
  fi
  $CLOUDFLARED_BIN tunnel --protocol http2 --no-autoupdate run --token eyJhIjoiYzAwZjE3NWZmZDg3NTk5MzMyYWE5Njk1ZmU1MjcxN2YiLCJ0IjoiMWQxY2QzOTktYWNjNC00NDJjLWJhMzEtZGZkZDU2MDNhMzJlIiwicyI6ImFhYWFhYWFhYWFhYWFhYWFhYWFhYWFhYWFhYWFhYWFhIn0= > /tmp/cf.log 2>&1 &
fi

# ── Sesiones persistentes de deepseek ──
# El wrapper persistent-deepseek.sh asegura que deepseek SIGA CORRIENDO
# aunque el browser se desconecte (celular bloqueado, laptop cerrada).
# En vez de "tmux new-session" (que muere con el WebSocket),
# usa "tmux attach-session" sobre una sesión pre-creada y detached.
chmod +x /workspace/scripts/persistent-deepseek.sh

# Limpiar sesiones huérfanas del modelo anterior (nombres numéricos)
tmux list-sessions -F '#{session_name}' 2>/dev/null | grep -E '^[0-9]+$' | while read -r s; do
  tmux kill-session -t "$s" 2>/dev/null || true
done

exec ttyd --writable -t fontSize=22 -t fontFamily=monospace -t cursorBlink=true -t cursorStyle=block -t screenReaderMode=true --ping-interval 30 --port 7681 /workspace/scripts/persistent-deepseek.sh