#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
# clean-test-artifacts.sh — Limpia TODOS los artefactos de tests
# ═══════════════════════════════════════════════════════════════
# Borra: screenshots, videos, traces, HTML reports, coverage, etc.
# después de que los tests/despliegues se completan.
#
# Uso:
#   bash scripts/clean-test-artifacts.sh             # Borra todo
#   bash scripts/clean-test-artifacts.sh keep=24h    # Mantiene 24h
#   bash scripts/clean-test-artifacts.sh dry-run     # Solo muestra qué borraría
# ═══════════════════════════════════════════════════════════════

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_DIR"

# Args
DRY_RUN=false
KEEP_HOURS=0
for arg in "$@"; do
  case "$arg" in
    dry-run) DRY_RUN=true ;;
    keep=*) KEEP_HOURS="${arg#keep=}" ;;
  esac
done

# Patrones de artefactos de tests a limpiar
PATTERNS=(
  "test-results"           # Screenshots y outputs de Playwright
  "playwright-report"      # HTML report de Playwright
  "playwright/.cache"      # Cache de Playwright
  ".nyc_output"            # Coverage NYC
  "coverage"               # Coverage reports
  "blob-report"            # Blob reports
  "mochawesome-report"     # Mochawesome reports
  "allure-report"          # Allure reports
  "cypress/videos"         # Cypress videos
  "cypress/screenshots"     # Cypress screenshots
  "junit.xml"              # JUnit reports
  "test-results.xml"        # Test result XMLs
  "lighthouse"             # Lighthouse reports
  "lighthouse-report.html" # Lighthouse HTML
)

# Archivos sueltos comunes
FILES=(
  "test_wpp_qr.png"
  "chatwoot_webhook_test*.json"
  "*.test.png"
  "*.test.jpg"
  "*.test.gif"
  "*.test.mp4"
  "*.test.webm"
  "playwright.config.ts.bak"
  "vitest.config.ts.bak"
)

count=0
size_freed=0

# Función para calcular tamaño
get_size() {
  du -sb "$1" 2>/dev/null | awk '{print $1}' || echo 0
}

# Función para borrar con logging
remove() {
  local target="$1"
  if [ -e "$target" ]; then
    local size=$(get_size "$target")
    if [ "$DRY_RUN" = true ]; then
      echo "  [DRY] borraría: $target ($(numfmt --to=iec $size 2>/dev/null || echo ${size}B))"
    else
      rm -rf "$target"
      echo "  ✓ borrado: $target ($(numfmt --to=iec $size 2>/dev/null || echo ${size}B))"
    fi
    count=$((count + 1))
    size_freed=$((size_freed + size))
  fi
}

echo "═══════════════════════════════════════════════════════════"
echo " LIMPIEZA DE ARTEFACTOS DE TESTS"
echo "═══════════════════════════════════════════════════════════"
echo " Proyecto: $PROJECT_DIR"
echo " Dry run:  $DRY_RUN"
if [ "$KEEP_HOURS" -gt 0 ]; then
  echo " Mantener: archivos de las últimas $KEEP_HOURS horas"
fi
echo ""

# Limpiar directorios
echo "─── Directorios ───"
for pattern in "${PATTERNS[@]}"; do
  # Si el patrón es una ruta relativa
  for path in $pattern; do
    if [ -d "$path" ]; then
      # Si KEEP_HOURS está activo, filtrar por fecha
      if [ "$KEEP_HOURS" -gt 0 ]; then
        find "$path" -type f -mmin +$((KEEP_HOURS * 60)) -delete 2>/dev/null || true
        if [ -z "$(ls -A "$path" 2>/dev/null)" ]; then
          remove "$path"
        else
          echo "  ⏳ mantenido: $path (archivos < $KEEP_HOURS h)"
        fi
      else
        remove "$path"
      fi
    fi
  done
done

# Limpiar archivos sueltos
echo ""
echo "─── Archivos sueltos ───"
for pattern in "${FILES[@]}"; do
  # Buscar archivos que coincidan con el patrón
  if [[ "$pattern" == *"*"* ]]; then
    # Es un glob pattern
    matches=$(find . -maxdepth 3 -name "$pattern" -type f 2>/dev/null | head -20)
    for match in $matches; do
      if [ "$KEEP_HOURS" -gt 0 ]; then
        # Verificar edad
        mtime=$(stat -c %Y "$match" 2>/dev/null || echo 0)
        now=$(date +%s)
        age_min=$(( (now - mtime) / 60 ))
        if [ "$age_min" -gt $((KEEP_HOURS * 60)) ]; then
          remove "$match"
        fi
      else
        remove "$match"
      fi
    done
  else
    if [ -f "$pattern" ]; then
      if [ "$KEEP_HOURS" -gt 0 ]; then
        age_min=$(( ($(date +%s) - $(stat -c %Y "$pattern" 2>/dev/null || echo 0)) / 60 ))
        if [ "$age_min" -gt $((KEEP_HOURS * 60)) ]; then
          remove "$pattern"
        fi
      else
        remove "$pattern"
      fi
    fi
  fi
done

# Resumen
echo ""
echo "═══════════════════════════════════════════════════════════"
if [ "$DRY_RUN" = true ]; then
  echo " DRY RUN: se borrarían $count archivos/directorios"
else
  echo " LIMPIEZA COMPLETADA"
  echo " Archivos/dirs eliminados: $count"
  echo " Espacio liberado: $(numfmt --to=iec $size_freed 2>/dev/null || echo ${size_freed}B)"
fi
echo "═══════════════════════════════════════════════════════════"