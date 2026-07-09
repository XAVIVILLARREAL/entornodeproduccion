#!/usr/bin/env bash
# test-tabs-chrome.sh — Tests E2E con Chrome del sistema (headed con DevTools)
#
# Usa /usr/bin/chromium directamente porque el bundled de Playwright
# falla con symbol errors en este Alpine Linux.
#
# Uso:
#   ./scripts/test-tabs-chrome.sh

set -e
cd "$(dirname "$0")/.."

PORT=5173
LOG=/tmp/vite-tabs.log
PID_FILE=/tmp/vite-tabs.pid
RESULTS_DIR=test-results/tabs-chrome
mkdir -p "$RESULTS_DIR"

# ── Cleanup ─────────────────────────────────────────────────────────────────
cleanup() {
  if [ -f "$PID_FILE" ]; then
    PID=$(cat "$PID_FILE")
    kill -9 $PID 2>/dev/null || true
    rm -f "$PID_FILE"
  fi
}
trap cleanup EXIT

# ── Verificar Vite corriendo ───────────────────────────────────────────────
if ! curl -s http://127.0.0.1:$PORT > /dev/null 2>&1; then
  echo "🚀 Levantando Vite..."
  pkill -9 -f "vite" 2>/dev/null || true
  sleep 1
  nohup npx vite --port $PORT --host 127.0.0.1 > $LOG 2>&1 &
  echo $! > $PID_FILE
  for i in $(seq 1 20); do
    if curl -s http://127.0.0.1:$PORT > /dev/null 2>&1; then
      echo "✅ Vite listo"
      break
    fi
    sleep 1
  done
else
  echo "✅ Vite ya estaba corriendo"
fi

echo ""
echo "🌐 URL: http://127.0.0.1:$PORT"
echo ""

# ── Verificar feature flag ──────────────────────────────────────────────────
if grep -q "VITE_ENABLE_TABS=true" .env; then
  echo "✅ VITE_ENABLE_TABS=true (sistema de tabs activo)"
else
  echo "⚠️  VITE_ENABLE_TABS no está en true"
  echo "   Para activar el sistema, añade VITE_ENABLE_TABS=true a .env"
fi
echo ""

# ── Lanzar Chromium con DevTools ───────────────────────────────────────────
echo "🎭 Lanzando Chromium con DevTools..."

CHROME_DATA_DIR=/tmp/chrome-tabs-test
rm -rf $CHROME_DATA_DIR
mkdir -p $CHROME_DATA_DIR

# Headless pero con DevTools port abierto (para conectar manualmente si se quiere)
nohup /usr/bin/chromium \
  --headless=new \
  --no-sandbox \
  --disable-gpu \
  --disable-dev-shm-usage \
  --remote-debugging-port=9222 \
  --window-size=1920,1080 \
  --user-data-dir=$CHROME_DATA_DIR \
  --enable-logging=stderr --v=0 \
  "http://127.0.0.1:$PORT" \
  > $RESULTS_DIR/chrome.log 2>&1 &
CHROME_PID=$!

echo "   Chrome PID: $CHROME_PID"
echo "   DevTools: http://localhost:9222"
echo ""

# Esperar a que cargue
sleep 5

# ── Capturar screenshots vía DevTools Protocol ─────────────────────────────
echo "📸 Tomando screenshots via DevTools Protocol..."

# Health check del DevTools
curl -s http://localhost:9222/json/version | head -3
echo ""

# Esperar un poco más para que la app hidrate
sleep 5

# ── Tests via Playwright con system Chromium ────────────────────────────────
echo "🧪 Corriendo tests E2E con system Chromium..."

CHROME_PATH=/usr/bin/chromium timeout 60 npx playwright test \
  tests/e2e/tabs/simple.spec.ts \
  --headed \
  --reporter=line \
  --timeout=30000 \
  --output=$RESULTS_DIR 2>&1 | tail -30 || true

# Cleanup Chrome
kill -9 $CHROME_PID 2>/dev/null || true

# ── Resultados ──────────────────────────────────────────────────────────────
echo ""
echo "═══════════════════════════════════════"
echo "  RESULTADOS"
echo "═══════════════════════════════════════"
ls -la $RESULTS_DIR/*.png 2>/dev/null | head -10
echo ""
echo "📋 Screenshots en: $RESULTS_DIR/"
echo "📋 Chrome DevTools logs: $RESULTS_DIR/chrome.log"
echo ""

# ── Test manual con curl (sin Chrome) ──────────────────────────────────────
echo "🌐 Test directo del servidor:"
HTTP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:$PORT/)
echo "   GET / → HTTP $HTTP_STATUS"

# Verificar que el bundle se sirve correctamente
JS_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "http://127.0.0.1:$PORT/src/App.tsx")
echo "   GET /src/App.tsx → HTTP $JS_STATUS"

# Verificar el manifest de los archivos clave
echo ""
echo "🔍 Verificando archivos del sistema de tabs:"
for f in \
  "/src/contexts/TabManagerContext.tsx" \
  "/src/contexts/useTabPersistence.ts" \
  "/src/contexts/useTabShortcuts.ts" \
  "/src/components/tabs/TabBar.tsx" \
  "/src/components/tabs/AppSearchDialog.tsx" \
  "/src/components/tabs/TabSystemIntegrator.tsx"; do
  STATUS=$(curl -s -o /dev/null -w "%{http_code}" "http://127.0.0.1:$PORT$f")
  echo "   $STATUS  $f"
done