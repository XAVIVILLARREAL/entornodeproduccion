#!/bin/bash
# persistent-deepseek.sh
# Wrapper para ttyd: crea una sesión tmux persistente y se adjunta.
# Cuando ttyd se desconecta (celular bloqueado, laptop cerrada),
# tmux detiene la sesión pero NO la mata.
# Al reconectar, te re-adjuntas al mismo proceso deepseek corriendo.
#
# Uso desde init-deepseek-container.sh:
#   ttyd ... persistent-deepseek.sh

SESSION_NAME="${DEEPSEEK_SESSION:-deepseek-main}"

# Crear sesión persistente si no existe
# Se crea detached (-d) para que no muera cuando el cliente se desconecte
if ! tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
  tmux new-session -d -s "$SESSION_NAME" 'deepseek --yolo'
  echo "[persistent-deepseek] Creada sesión tmux '$SESSION_NAME'" >&2
fi

# Adjuntarse a la sesión existente
# Cuando ttyd envía SIGHUP al cerrar WebSocket, solo el cliente attach muere.
# La sesión tmux subyacente sigue viva con deepseek adentro.
exec tmux attach-session -t "$SESSION_NAME"
