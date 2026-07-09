#!/bin/bash
# cleanup-tmux-sessions.sh
# Mantiene solo las últimas N sesiones de tmux activas.
# Las sesiones viejas se matan automáticamente.
# El historial de DeepSeek TUI se conserva independientemente.
#
# Uso: ./scripts/cleanup-tmux-sessions.sh [N]
#   N = número de sesiones a conservar (default: 10)

KEEP=${1:-10}
LOG=/tmp/tmux-cleanup.log

echo "[$(date)] Iniciando limpieza: conservar $KEEP sesiones" >> "$LOG"

TOTAL=$(tmux list-sessions 2>/dev/null | wc -l)
echo "[$(date)] Total actual: $TOTAL sesiones" >> "$LOG"

if [ "$TOTAL" -le "$KEEP" ]; then
  echo "[$(date)] Solo $TOTAL sesiones, no requiere limpieza" >> "$LOG"
  exit 0
fi

# Excluir sesiones persistentes (deepseek-main, deepseek-alt, etc.)
# Se listan solo sesiones numéricas (las creadas por el modelo antiguo de ttyd).
# Las persistentes se manejan aparte en init-deepseek-container.sh.
tmux list-sessions -F '#{session_name}' 2>/dev/null \
  | grep -E '^[0-9]+$' \
  | sort -n \
  | head -n -"$KEEP" \
  | while read -r s; do
  echo "[$(date)] Matando sesión tmux $s..." >> "$LOG"
  tmux kill-session -t "$s" 2>/dev/null && echo "[$(date)]   OK: $s" >> "$LOG" || echo "[$(date)]   Error al matar $s" >> "$LOG"
done

RESTANTES=$(tmux list-sessions 2>/dev/null | wc -l)
echo "[$(date)] Limpieza completada. Sesiones restantes: $RESTANTES" >> "$LOG"
