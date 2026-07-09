#!/bin/bash
# ============================================================
#  WATCHDOG — Monitoreo de Contenedores Críticos
#  Versión: 1.0
#  Fecha: 2026-07-03
#  Descripción: Verifica cada 60s que los contenedores críticos
#               estén "Up". Si encuentra uno en "Created" o
#               "Exited", lo reinicia automáticamente.
#
#  Instalación (como root en el servidor):
#    chmod +x /opt/watchdog.sh
#    crontab -e
#    * * * * * /opt/watchdog.sh >> /var/log/watchdog.log 2>&1
# ============================================================

set -euo pipefail

LOG_TAG="[WATCHDOG]"
NOW=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date)

# ── Contenedores críticos que deben estar siempre "Up" ──
CRITICAL_CONTAINERS=(
  "compose-compress-primary-pixel-j3w4i4-erp-app-1"
  "compose-compress-primary-pixel-j3w4i4-chatwoot-web-1"
  "compose-compress-primary-pixel-j3w4i4-postgres-db-1"
  "compose-compress-primary-pixel-j3w4i4-postgrest-1"
  "compose-compress-primary-pixel-j3w4i4-nginx-1"
  "compose-compress-primary-pixel-j3w4i4-chatwoot-redis-1"
  "compose-compress-primary-pixel-j3w4i4-evolution-api-1"
  "compose-compress-primary-pixel-j3w4i4-minio-1"
)

# ── URLs públicas para health check externo ──
PUBLIC_URLS=(
  "https://erp.xtremediagnostics.com"
  "https://chatwoot.xtremediagnostics.com"
  "https://mcp-inmortal.xtremediagnostics.com/health"
)

RESTARTED=false

echo "$LOG_TAG $NOW — Verificando contenedores..."

for CONTAINER in "${CRITICAL_CONTAINERS[@]}"; do
  STATUS=$(docker inspect "$CONTAINER" --format '{{.State.Status}}' 2>/dev/null || echo "not_found")

  case "$STATUS" in
    running)
      echo "$LOG_TAG $NOW — ✅ $CONTAINER: running"
      ;;
    created|exited|dead)
      echo "$LOG_TAG $NOW — ⚠️ $CONTAINER: $STATUS — reiniciando..."
      docker start "$CONTAINER" 2>/dev/null || docker compose -p compose-compress-primary-pixel-j3w4i4 up -d --no-deps "$CONTAINER" 2>/dev/null || true
      RESTARTED=true
      ;;
    not_found)
      echo "$LOG_TAG $NOW — ❌ $CONTAINER: NO EXISTS — reintentando compose..."
      docker compose -p compose-compress-primary-pixel-j3w4i4 up -d --no-deps "$CONTAINER" 2>/dev/null || true
      RESTARTED=true
      ;;
    *)
      echo "$LOG_TAG $NOW — ⚠️ $CONTAINER: estado desconocido '$STATUS'"
      ;;
  esac
done

# ── Verificar URLs públicas (solo si no hubo restarts recientes) ──
if [ "$RESTARTED" = false ]; then
  for URL in "${PUBLIC_URLS[@]}"; do
    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" --max-time 10 "$URL" 2>/dev/null || echo "000")
    if [ "$HTTP_CODE" = "000" ] || [ "$HTTP_CODE" -ge "500" ]; then
      echo "$LOG_TAG $NOW — ❌ $URL → HTTP $HTTP_CODE"
    fi
  done
fi

# ── Verificar que el bridge inmortal responda ──
BRIDGE_HEALTH=$(curl -s --max-time 10 "http://localhost:8003/health" -H "X-API-Key: xtreme-god-immortal-v1-k9x8m3p2q7" 2>/dev/null || echo "fail")
if [ "$BRIDGE_HEALTH" = "fail" ]; then
  echo "$LOG_TAG $NOW — ❌ Immortal bridge no responde en :8003"
  systemctl restart modo-dios-inmortal 2>/dev/null || true
fi

# ── Health check de Dokploy (si existe) ──
DOKPLOY_HEALTH=$(curl -s -o /dev/null -w "%{http_code}" --max-time 10 "http://localhost:3120/" 2>/dev/null || echo "000")
if [ "$DOKPLOY_HEALTH" = "502" ] || [ "$DOKPLOY_HEALTH" = "000" ]; then
  echo "$LOG_TAG $NOW — ⚠️ Dokploy HTTP $DOKPLOY_HEALTH — podría necesitar restart del proxy"
fi

echo "$LOG_TAG $NOW — Completo."
