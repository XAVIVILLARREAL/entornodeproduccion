#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
# test-verify.sh — Auto-verificación para IA
# 
# Ejecuta tests en orden de criticidad y produce un reporte JSON
# que la IA puede parsear para decidir si los cambios son seguros.
#
# Uso:
#   ./scripts/test-verify.sh              # Todas las capas
#   ./scripts/test-verify.sh --smoke       # Solo smoke tests
#   ./scripts/test-verify.sh --json        # Salida JSON para IA
# ═══════════════════════════════════════════════════════════════
set -euo pipefail

MODE="${1:-all}"
JSON_OUTPUT=false
[[ "${2:-}" == "--json" ]] && JSON_OUTPUT=true

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

PASSED=0
FAILED=0
TOTAL=0
START_TIME=$(date +%s)
RESULTS_JSON='{"tests": [], "summary": {}}'

log_section() {
  echo -e "\n${CYAN}━━━ $1 ━━━${NC}"
}

run_layer() {
  local layer="$1"
  local dir="$2"
  local label="$3"
  
  log_section "$label"
  
  # Run Playwright with JSON reporter for machine parsing
  local report_file="test-results-${layer}.json"
  npx playwright test "$dir" \
    --reporter=json \
    --config=playwright.config.ts \
    > "$report_file" 2>&1 || true
  
  # Parse results
  if [ -f "$report_file" ]; then
    local passed=0
    local failed=0
    passed=$(grep -c '"status": "passed"' "$report_file" 2>/dev/null || true)
    failed=$(grep -c '"status": "failed"' "$report_file" 2>/dev/null || true)
    passed=${passed:-0}
    failed=${failed:-0}
    local total=$((passed + failed))
    
    PASSED=$((PASSED + passed))
    FAILED=$((FAILED + failed))
    TOTAL=$((TOTAL + total))
    
    if [ "$failed" -eq 0 ]; then
      echo -e "  ${GREEN}✓ $passed/$total pasaron${NC}"
    else
      echo -e "  ${RED}✗ $failed/$total fallaron${NC}"
      # Show failed test names
      grep -o '"title":"[^"]*"' "$report_file" | head -20 || true
    fi
  fi
}

echo -e "${CYAN}"
echo "╔══════════════════════════════════════╗"
echo "║   ERP TEST VERIFY — Auto-Verifier   ║"
echo "╚══════════════════════════════════════╝"
echo -e "${NC}"

case "$MODE" in
  all)
    run_layer "smoke" "tests/smoke" "🧪 SMOKE — ¿La app carga?"
    run_layer "integration" "tests/integration" "🔌 INTEGRATION — ¿API y navegación OK?"  
    run_layer "e2e" "tests/e2e" "💰 E2E — ¿Flujo de negocio OK?"
    run_layer "visual" "tests/visual" "📸 VISUAL — ¿Regresión visual?"
    ;;
  smoke)
    run_layer "smoke" "tests/smoke" "🧪 SMOKE — ¿La app carga?"
    ;;
  integration)
    run_layer "integration" "tests/integration" "🔌 INTEGRATION — ¿API y navegación OK?"
    ;;
  e2e)
    run_layer "e2e" "tests/e2e" "💰 E2E — ¿Flujo de negocio OK?"
    ;;
  *)
    echo "Uso: $0 [all|smoke|integration|e2e] [--json]"
    exit 1
    ;;
esac

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

# ── Resumen Final ──────────────────────────
echo ""
echo -e "${CYAN}════════════════════════════════════════${NC}"
if [ "$FAILED" -eq 0 ]; then
  echo -e "  ${GREEN}✅ ALL TESTS PASSED ($TOTAL tests)${NC}"
  EXIT_CODE=0
else
  echo -e "  ${RED}❌ $FAILED/$TOTAL FAILED${NC}"
  EXIT_CODE=1
fi
echo -e "  ⏱️  ${DURATION}s"
echo -e "${CYAN}════════════════════════════════════════${NC}"

# ── Salida JSON para IA ────────────────────
if $JSON_OUTPUT; then
  cat <<JSONEOF
{
  "verification": {
    "passed": $PASSED,
    "failed": $FAILED,
    "total": $TOTAL,
    "duration_seconds": $DURATION,
    "success": $([ "$FAILED" -eq 0 ] && echo "true" || echo "false"),
    "timestamp": "$(date -Iseconds)"
  }
}
JSONEOF
fi

exit $EXIT_CODE
