#!/usr/bin/env bash
# =============================================================================
# test-tabs-headed.sh — Levanta Vite + corre Playwright E2E con Chrome visible
# =============================================================================
# Pre-requisito: tener credenciales de prueba en .env o env vars
#   E2E_USERNAME=admin E2E_PASSWORD=admin
#
# Uso:
#   chmod +x scripts/test-tabs-headed.sh
#   ./scripts/test-tabs-headed.sh
# =============================================================================

set -e

cd "$(dirname "$0")/.."

PORT=5173
LOG=/tmp/vite-tabs.log
PID_FILE=/tmp/vite-tabs.pid

# ── Cleanup al salir ─────────────────────────────────────────────────────────
cleanup() {
  echo ""
  echo "🧹 Limpiando..."
  if [ -f "$PID_FILE" ]; then
    PID=$(cat "$PID_FILE")
    kill -9 $PID 2>/dev/null || true
    rm -f "$PID_FILE"
  fi
}
trap cleanup EXIT

# ── Verificar dependencias ───────────────────────────────────────────────────
if ! command -v npx &> /dev/null; then
  echo "❌ npx no disponible"
  exit 1
fi

# ── Verificar feature flag ───────────────────────────────────────────────────
if [ ! -f .env ]; then
  echo "❌ .env no existe. Cópialo de .env.example"
  exit 1
fi

if ! grep -q "VITE_ENABLE_TABS=true" .env; then
  echo "⚠️  VITE_ENABLE_TABS no está en true. Añadiendo..."
  echo "VITE_ENABLE_TABS=true" >> .env
fi

# ── Matar cualquier Vite anterior ────────────────────────────────────────────
pkill -9 -f "vite.*--port $PORT" 2>/dev/null || true
sleep 1

# ── Levantar Vite ────────────────────────────────────────────────────────────
echo "🚀 Levantando Vite con VITE_ENABLE_TABS=true..."
VITE_ENABLE_TABS=true nohup npx vite --port $PORT --host 127.0.0.1 > $LOG 2>&1 &
VITE_PID=$!
echo $VITE_PID > $PID_FILE
echo "   PID: $VITE_PID"
echo "   Log: $LOG"

# Esperar a que esté listo
echo "⏳ Esperando a que Vite esté listo..."
for i in $(seq 1 30); do
  if curl -s http://127.0.0.1:$PORT > /dev/null 2>&1; then
    echo "✅ Vite listo en http://127.0.0.1:$PORT"
    break
  fi
  sleep 1
done

if ! curl -s http://127.0.0.1:$PORT > /dev/null 2>&1; then
  echo "❌ Vite no arrancó. Log:"
  tail -30 $LOG
  exit 1
fi

# ── Correr Playwright ────────────────────────────────────────────────────────
echo ""
echo "🎭 Corriendo Playwright E2E (headed)..."
echo ""

PLAYWRIGHT_LOCAL=1 npx playwright test tests/e2e/tabs \
  --headed \
  --reporter=list \
  --timeout=60000 \
  "$@"

EXIT_CODE=$?

# ── Screenshots finales ──────────────────────────────────────────────────────
if [ -d "test-results" ]; then
  echo ""
  echo "📸 Screenshots y traces en: test-results/"
fi

exit $EXIT_CODE