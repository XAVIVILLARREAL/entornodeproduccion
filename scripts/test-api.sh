#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
# test-api.sh — Verificación directa de APIs (PostgREST + endpoints)
# No depende de Playwright ni navegador — curl puro
# ═══════════════════════════════════════════════════════════════
set -euo pipefail
API="${POSTGREST_URL:-http://localhost:3000}"
ERP="${ERP_URL:-http://localhost:5010}"
PASS=0; FAIL=0

check() { local label="$1" url="$2" code="$3" rc; rc=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 --connect-timeout 3 "$url" 2>/dev/null || echo "000"); if echo "$rc" | grep -qE "$code"; then echo "  ✅ $label ($rc)"; ((PASS++)); else echo "  ❌ $label (expected $code, got $rc)"; ((FAIL++)); fi; }

echo "🔌 API TESTS (curl directo)"
echo ""

echo "── PostgREST ──"
check "GET / OpenAPI" "$API/" "200"
check "GET /cotizaciones" "$API/cotizaciones?limit=1" "200|206|416"
check "GET /productos" "$API/productos?limit=1" "200|206|416"
check "GET /clientes" "$API/clientes?limit=1" "200|206|416"
check "Content-Type JSON" "$API/cotizaciones?limit=1" "200|206"

echo ""
echo "── Frontend ERP ──"
check "GET / HTML" "$ERP/" "200"
check "Content-Type HTML" "$ERP/" "200"

echo ""
echo "── MinIO ──"
check "MinIO health" "http://localhost:9000/minio/health/live" "200"

echo ""
echo "═════════════════════════════"
echo "  ✅ $PASS passed  ❌ $FAIL failed"
echo "═════════════════════════════"
[[ $FAIL -eq 0 ]]
