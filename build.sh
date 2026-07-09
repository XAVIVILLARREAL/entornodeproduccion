#!/bin/bash
# ============================================
# 🟦 ERP Bridge + Chatwoot — Self-Contained Build
# ============================================
# Un solo comando construye todo y lo levanta
#
# Uso:
#   ./build.sh           → construye y levanta con .env
#   ./build.sh fresh     → construye desde cero sin cache
#   ./build.sh local     → construye y levanta con defaults autocontenidos
# ============================================

set -e
cd "$(dirname "$0")"

echo ""
echo "╔═══════════════════════════════════════════════╗"
echo "║  🟦  ERP Bridge + Chatwoot  🟦               ║"
echo "║  Build autocontenido                          ║"
echo "╚═══════════════════════════════════════════════╝"
echo ""

# ── Detectar modo ──
ENV_FILE=".env"
CACHE_OPT=""
MODE="${1:-}"

if [ "$MODE" = "fresh" ]; then
  CACHE_OPT="--no-cache"
fi
if [ "$MODE" = "local" ]; then
  ENV_FILE=".env.selfcontained"
  echo "[INFO] Usando config autocontenida: $ENV_FILE"
fi

# ── 1. Construir bundles del bridge ──
echo "[1/3] Construyendo bundles del bridge..."

if [ ! -d "node_modules" ]; then
  echo "[INFO] Instalando dependencias..."
  npm install
fi

echo "[INFO] Build: erp-bridge.js..."
npx vite build --config vite.bridge.config.ts || echo "[WARN] Bridge build fallo, continuando..."

echo "[INFO] Build: sidecar-bundle.js..."
npx vite build --config vite.sidecar.config.ts || echo "[WARN] Sidecar build fallo, continuando..."

echo "[INFO] Build: ERP app principal..."
echo "[INFO] Regenerando buildInfo desde git..."
node scripts/generate-build-info.cjs || echo "[WARN] generate-build-info fallo, usando info existente"
npx vite build || echo "[WARN] App build fallo, continuando..."

# ── 2. Verificar bundles ──
echo ""
echo "[2/3] Verificando bundles..."
[ -f dist-erp-bridge/erp-bridge.js ] && echo "  ✅ erp-bridge.js listo" || echo "  ⚠️  erp-bridge.js no encontrado"
[ -f dist-sidecar/sidecar-bundle.js ] && echo "  ✅ sidecar-bundle.js listo" || echo "  ⚠️  sidecar-bundle.js no encontrado"

# ── 3. Docker Compose ──
echo ""
echo "[3/3] Levantando servicios con Docker Compose..."
echo ""
docker compose --env-file "$ENV_FILE" up -d --build $CACHE_OPT

if [ $? -eq 0 ]; then
  echo ""
  echo "╔═══════════════════════════════════════════════╗"
  echo "║  ✅  TODO LISTO                              ║"
  echo "║                                             ║"
  echo "║  Chatwoot: http://localhost:3000              ║"
  echo "║  ERP App:   http://localhost:5010              ║"
  echo "║  MinIO:     http://localhost:9001              ║"
  echo "║                                             ║"
  echo "║  Primera vez? Ejecuta Chatwoot:              ║"
  echo "║    Crear cuenta en http://localhost:3000       ║"
  echo "║    Ir a Settings → API Tokens → Generar       ║"
  echo "║    Copiar token a .env como CHATWOOT_API_TOKEN║"
  echo "║    Luego: docker compose restart chatwoot-web ║"
  echo "╚═══════════════════════════════════════════════╝"
else
  echo ""
  echo "[ERROR] Docker Compose fallo. Revisa los logs."
  exit 1
fi
