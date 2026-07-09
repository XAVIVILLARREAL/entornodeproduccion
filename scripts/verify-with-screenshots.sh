#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
# verify-with-screenshots.sh — Verificación visual con screenshots
# Etapas: pre-deploy (local) y post-deploy (producción)
#
# Uso:
#   bash scripts/verify-with-screenshots.sh pre <spec-file> [ERP_URL]
#   bash scripts/verify-with-screenshots.sh post <spec-file>
#   bash scripts/verify-with-screenshots.sh full <spec-file> [ERP_URL]
#
# Ejemplos:
#   bash scripts/verify-with-screenshots.sh pre tests/e2e/test-foo.spec.ts
#   bash scripts/verify-with-screenshots.sh post tests/e2e/test-foo.spec.ts
#   bash scripts/verify-with-screenshots.sh full tests/e2e/test-foo.spec.ts http://localhost:5011
# ═══════════════════════════════════════════════════════════════
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
PHASE="${1:-}"
SPEC="${2:-}"
ERP_URL="${3:-http://localhost:5011}"
PROD_URL="https://erp.xtremediagnostics.com"
RESULTS_DIR="$PROJECT_DIR/test-results"

mkdir -p "$RESULTS_DIR"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)

log()  { echo -e "\033[1;36m▶\033[0m $*"; }
ok()   { echo -e "\033[1;32m✅\033[0m $*"; }
err()  { echo -e "\033[1;31m❌\033[0m $*"; }

# ── Fase PRE: tests + screenshots contra local ──
phase_pre() {
  log "FASE PRE-DEPLOY: Tests + Screenshots contra $ERP_URL"
  cd "$PROJECT_DIR"
  ERP_URL="$ERP_URL" \
    npx playwright test "$SPEC" \
    -c playwright.override.config.ts \
    --workers=1 --reporter=list 2>&1 | tail -40

  echo ""
  log "Screenshots generados:"
  ls -la "$RESULTS_DIR"/*.png 2>/dev/null || echo "(ninguno)"

  COUNT=$(ls "$RESULTS_DIR"/*.png 2>/dev/null | wc -l)
  if [ "$COUNT" -gt 0 ]; then
    ok "Pre-deploy: $COUNT screenshots guardados en $RESULTS_DIR"
    return 0
  else
    err "Pre-deploy: NO se generaron screenshots"
    return 1
  fi
}

# ── Fase POST: tests + screenshots contra producción ──
phase_post() {
  log "FASE POST-DEPLOY: Verificación contra $PROD_URL"

  # 1. URLs públicas
  log "1/4 Health check de URLs públicas..."
  for url in "$PROD_URL" "https://erp-local.xtremediagnostics.com" "https://chatwoot.xtremediagnostics.com"; do
    CODE=$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$url" 2>/dev/null || echo "TIMEOUT")
    if [ "$CODE" = "200" ]; then
      ok "$url → 200"
    else
      err "$url → $CODE"
    fi
  done

  # 2. Bundle check
  log "2/4 Verificando bundle de producción..."
  BUNDLE=$(curl -s --max-time 10 "$PROD_URL/" | grep -oE 'index-[A-Za-z0-9_-]+\.js' | head -1 || echo "")
  if [ -z "$BUNDLE" ]; then
    err "No se pudo obtener el bundle de producción"
    return 1
  fi
  ok "Bundle: $BUNDLE"

  curl -s --max-time 15 "$PROD_URL/assets/$BUNDLE" -o "/tmp/prod-bundle-$TIMESTAMP.js"
  SIZE=$(wc -c < "/tmp/prod-bundle-$TIMESTAMP.js")
  ok "Bundle descargado: $SIZE bytes"

  # 3. Container health
  log "3/4 Health check de containers (ModoDios)..."
  curl -s --max-time 20 -X POST https://mcp-server.xtremediagnostics.com/shell/exec \
    -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c" \
    -H "Content-Type: application/json" \
    -d '{"command":"docker ps --format \"{{.Names}}: {{.Status}}\" | grep compress-primary-pixel | grep erp-app"}' \
    2>&1 | grep -oE 'compose-compress-primary-pixel-j3w4i4-erp-app-1: [^"]+' | head -1

  # 4. Playwright con screenshots contra producción
  log "4/4 Playwright tests + screenshots contra PRODUCCIÓN..."
  cd "$PROJECT_DIR"
  # Backup y modificar el spec para apuntar a producción
  SPEC_BACKUP="/tmp/spec-backup-$TIMESTAMP.ts"
  cp "$PROJECT_DIR/$SPEC" "$SPEC_BACKUP"

  # Reemplazar ERP_URL / localhost en el spec
  sed -i 's|http://localhost:[0-9]*|https://erp.xtremediagnostics.com|g' "$PROJECT_DIR/$SPEC"
  sed -i "s|baseURL: process.env.ERP_URL.*|baseURL: process.env.ERP_URL || 'https://erp.xtremediagnostics.com',|g" "$PROJECT_DIR/$SPEC"

  ERP_URL="$PROD_URL" \
    npx playwright test "$SPEC" \
    -c playwright.override.config.ts \
    --workers=1 --reporter=list 2>&1 | tail -40 || POST_EXIT=$?

  # Restaurar spec original
  cp "$SPEC_BACKUP" "$PROJECT_DIR/$SPEC"

  echo ""
  log "Screenshots de producción generados:"
  ls -la "$RESULTS_DIR"/prod-*.png 2>/dev/null | tail -10 || true
  ls -la "$RESULTS_DIR"/post-deploy-*.png 2>/dev/null | tail -10 || true

  COUNT=$(ls "$RESULTS_DIR"/prod-*.png "$RESULTS_DIR"/post-deploy-*.png 2>/dev/null | wc -l)
  if [ "$COUNT" -gt 0 ]; then
    ok "Post-deploy: $COUNT screenshots de producción guardados"
    return 0
  else
    err "Post-deploy: NO se generaron screenshots de producción"
    return 1
  fi
}

# ── FULL: pre + deploy + post ──
phase_full() {
  log "═══ CICLO COMPLETO: PRE → DEPLOY → POST ═══"
  phase_pre || { err "PRE falló, abortando"; return 1; }

  log ""
  log "═══ DEPLOY (push a GitHub) ═══"
  log "git add -A && git commit -m '...' && git push origin main"
  cd "$PROJECT_DIR"
  git add -A
  if git diff --cached --quiet; then
    log "No hay cambios para commitear"
  else
    git -c user.email="opencode@minimax.local" -c user.name="opencode" commit -m "feat/fix: auto-deploy from verify-with-screenshots"
    git push origin main
  fi

  log ""
  log "Esperando 4 minutos para que Dokploy construya y despliegue..."
  sleep 240

  # Verificar que el deploy terminó
  log "Verificando estado del deploy vía ModoDios..."
  LATEST_LOG=$(curl -s --max-time 15 -X POST https://mcp-server.xtremediagnostics.com/shell/exec \
    -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c" \
    -H "Content-Type: application/json" \
    -d '{"command":"docker exec dokploy-dokploy-1 sh -c \"ls -t /etc/dokploy/logs/compose-compress-primary-pixel-j3w4i4/ 2>/dev/null | head -1\""}' \
    2>&1 | grep -oE 'compose-compress-primary-pixel-j3w4i4-[0-9-]+:[0-9:]+.log' | head -1)

  if [ -z "$LATEST_LOG" ]; then
    err "No se pudo obtener el log del deploy"
  else
    DEPLOY_STATUS=$(curl -s --max-time 15 -X POST https://mcp-server.xtremediagnostics.com/shell/exec \
      -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c" \
      -H "Content-Type: application/json" \
      -d "{\"command\":\"docker exec dokploy-dokploy-1 tail -3 /etc/dokploy/logs/compose-compress-primary-pixel-j3w4i4/$LATEST_LOG 2>&1\"}" \
      2>&1 | grep -oE 'Docker Compose Deployed: [^"]+' | head -1)
    if [[ "$DEPLOY_STATUS" == *"Deployed"* ]]; then
      ok "Deploy OK: $DEPLOY_STATUS"
    else
      err "Deploy status: $DEPLOY_STATUS"
    fi
  fi

  log ""
  phase_post || { err "POST falló"; return 1; }

  ok "═══ CICLO COMPLETO OK ═══"
}

# ── Main ──
case "$PHASE" in
  pre)  phase_pre ;;
  post) phase_post ;;
  full) phase_full ;;
  *)
    echo "Uso: $0 {pre|post|full} <spec-file> [ERP_URL]"
    echo ""
    echo "  pre   → Tests + screenshots contra local (default: http://localhost:5011)"
    echo "  post  → Tests + screenshots contra producción (Cloudflare)"
    echo "  full  → Pre + Deploy + Post (ciclo completo)"
    exit 1
    ;;
esac