#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
# git-checkpoint.sh — Punto de restauración automático
# Guarda el estado actual de git para poder volver si algo falla.
#
# Uso:
#   source scripts/git-checkpoint.sh save    # Guardar checkpoint
#   source scripts/git-checkpoint.sh drop    # Eliminar checkpoint (todo OK)
#   source scripts/git-checkpoint.sh restore # Volver al checkpoint (algo falló)
# ═══════════════════════════════════════════════════════════════
set -eu

CHECKPOINT_MSG="AUTO-CHECKPOINT-before-testing-$(date +%Y%m%d-%H%M%S)"

cmd_save() {
  # Guardar TODO (commiteado y no commiteado) en un stash
  if ! git diff --quiet || ! git diff --cached --quiet; then
    git stash push -m "$CHECKPOINT_MSG" 2>/dev/null
    echo "📦 Checkpoint guardado: '$CHECKPOINT_MSG'"
  else
    echo "📦 Working tree limpio — no hay cambios que guardar"
  fi
  # Guardar el HEAD actual como tag ligero
  git tag "checkpoint-$(date +%Y%m%d-%H%M%S)" 2>/dev/null || true
}

cmd_drop() {
  # Eliminar el stash del checkpoint (todo salió bien)
  local stash; stash=$(git stash list | grep "$CHECKPOINT_MSG" | head -1 | cut -d: -f1 2>/dev/null) || true
  if [ -n "${stash:-}" ]; then
    git stash drop "$stash" 2>/dev/null
    echo "🗑️  Checkpoint eliminado — cambios confirmados"
  fi
  # Limpiar tags viejos de checkpoint
  git tag -l 'checkpoint-*' | xargs -r git tag -d 2>/dev/null || true
}

cmd_restore() {
  echo "⚠️  ALGO FALLÓ — Restaurando al checkpoint..."
  # Restaurar stash
  local stash; stash=$(git stash list | grep -i "checkpoint-before-testing\|AUTO-CHECKPOINT" | head -1 | cut -d: -f1 2>/dev/null) || true
  if [ -n "${stash:-}" ]; then
    git stash pop "$stash" 2>/dev/null || git stash apply "$stash" 2>/dev/null
    echo "↩️  Cambios restaurados desde el checkpoint"
  fi
  # También revertir al último tag de checkpoint si existe
  local last_tag; last_tag=$(git tag -l 'checkpoint-*' | sort -r | head -1 2>/dev/null) || true
  if [ -n "${last_tag:-}" ]; then
    git reset --hard "$last_tag" 2>/dev/null
    echo "↩️  HEAD restaurado a $last_tag"
  fi
}

cmd_status() {
  echo "📦 Checkpoints activos:"
  git stash list 2>/dev/null | grep -i "checkpoint\|AUTO-CHECKPOINT" || echo "  (ninguno)"
  git tag -l 'checkpoint-*' 2>/dev/null || echo "  (sin tags)"
}

case "${1:-save}" in
  save)    cmd_save ;;
  drop)    cmd_drop ;;
  restore) cmd_restore ;;
  status)  cmd_status ;;
  *)       echo "Uso: $0 {save|drop|restore|status}"; exit 1 ;;
esac
