#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
# test-adaptive.sh — Selector inteligente de tests
#
# Detecta qué archivos cambiaron (via git diff), consulta el mapa
# de impacto, y ejecuta SOLO los tests necesarios. Si el cambio
# es muy amplio, escala a suite completa.
#
# Principio: CERO tests innecesarios. Mínimo gasto de tokens.
#
# Uso:
#   ./scripts/test-adaptive.sh                          # Último commit
#   ./scripts/test-adaptive.sh HEAD~3                   # Últimos 3 commits
#   ./scripts/test-adaptive.sh main..feature-x          # Rama vs main
#   ./scripts/test-adaptive.sh --files "src/App.tsx"    # Archivos específicos
#   ERP_URL="https://..." ./scripts/test-adaptive.sh    # Contra Cloudflare
# ═══════════════════════════════════════════════════════════════
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
IMPACT_MAP="$PROJECT_DIR/tests/impact-map.json"
ERP_URL="${ERP_URL:-http://localhost:5010}"
TIMEOUT="${TIMEOUT:-45000}"
WORKERS="${WORKERS:-1}"

# ── Parse args ──────────────────────────────
GIT_REF="${1:-HEAD}"
FILES_MODE=false
if [[ "${1:-}" == "--files" ]]; then
  FILES_MODE=true
  FILES_INPUT="${2:-}"
fi

# ── Funciones ───────────────────────────────
get_changed_files() {
  if $FILES_MODE; then
    echo "$FILES_INPUT" | tr ',' '\n' | sed 's/^ *//;s/ *$//'
  else
    # Último commit si no se especifica rango
    if [[ "$GIT_REF" == "HEAD" ]]; then
      git diff --name-only HEAD~1 2>/dev/null || git diff --name-only --cached 2>/dev/null || echo ""
    else
      git diff --name-only "$GIT_REF" 2>/dev/null || echo ""
    fi
  fi
}

resolve_suites() {
  local changed_file="$1"
  python3 -c "
import json, fnmatch, sys
try:
    with open('$IMPACT_MAP') as f:
        data = json.load(f)
except:
    print('')
    sys.exit(0)

file_path = '$changed_file'
for rule in data.get('rules', []):
    pattern = rule['pattern']
    if fnmatch.fnmatch(file_path, pattern):
        for s in rule.get('suites', []):
            print(s)
" 2>/dev/null
}

# ── MAIN ────────────────────────────────────
echo '{"adaptive_test_run": {'

# 1. Detectar cambios
CHANGED_FILES=$(get_changed_files)
if [ -z "$CHANGED_FILES" ]; then
  echo '"status": "no_changes", "message": "No hay cambios detectados. Nada que testear.", "tests_run": 0'
  echo '}}'
  exit 0
fi

FILE_COUNT=$(echo "$CHANGED_FILES" | grep -c . || echo 0)
echo "\"changed_files\": $FILE_COUNT,"

# 2. Resolver suites impactadas
declare -A SUITES_MAP
while IFS= read -r file; do
  [ -z "$file" ] && continue
  while IFS= read -r suite; do
    [ -z "$suite" ] && continue
    SUITES_MAP["$suite"]=1
  done < <(resolve_suites "$file")
done <<< "$CHANGED_FILES"

# 3. Decidir qué ejecutar
UNIQUE_SUITES=("${!SUITES_MAP[@]}")
SUITE_COUNT=${#UNIQUE_SUITES[@]}

if [ "$SUITE_COUNT" -eq 0 ]; then
  # Sin impacto detectado → smoke mínimo por seguridad
  SELECTED_SUITES=("smoke")
  DECISION="fallback"
elif [ "$SUITE_COUNT" -ge 4 ]; then
  # Impacto amplio → suite completa
  SELECTED_SUITES=("smoke" "integration" "e2e" "visual")
  DECISION="full_suite"
else
  SELECTED_SUITES=("${UNIQUE_SUITES[@]}")
  DECISION="targeted"
fi

echo "\"decision\": \"$DECISION\","
echo "\"impacted_suites\": ${SUITE_COUNT},"
echo "\"selected_suites\": [$(printf '"%s",' "${SELECTED_SUITES[@]}" | sed 's/,$//')],"

# 4. Mostrar mapping para trazabilidad
echo '"impact_details": ['
first=true
while IFS= read -r file; do
  [ -z "$file" ] && continue
  suites_for_file=$(resolve_suites "$file" | sort -u | tr '\n' ' ' | sed 's/ $//')
  [ -z "$suites_for_file" ] && suites_for_file="(default:smoke)"
  $first || echo ','
  echo -n "  {\"file\": \"$file\", \"triggers\": \"$suites_for_file\"}"
  first=false
done <<< "$CHANGED_FILES"
echo ''
echo '],'

# 5. Ejecutar tests
START_TIME=$(date +%s)
TOTAL_PASSED=0
TOTAL_FAILED=0
TOTAL_TESTS=0

for suite in "${SELECTED_SUITES[@]}"; do
  echo "\"${suite}_result\": " 
  
  RESULT=$(cd "$PROJECT_DIR" && \
    ERP_URL="$ERP_URL" \
    npx playwright test "tests/${suite}" \
      --workers="$WORKERS" \
      --reporter=json \
      --timeout="$TIMEOUT" \
      --quiet 2>&1 || true)
  
  # Extraer stats del JSON (con manejo de valores vacíos)
  PASSED=$(echo "$RESULT" | grep -c '"status": "passed"' 2>/dev/null) || PASSED=0
  FAILED=$(echo "$RESULT" | grep -c '"status": "failed"' 2>/dev/null) || FAILED=0
  SKIPPED=$(echo "$RESULT" | grep -c '"status": "skipped"' 2>/dev/null) || SKIPPED=0
  PASSED=${PASSED:-0}; FAILED=${FAILED:-0}; SKIPPED=${SKIPPED:-0}
  
  TOTAL_PASSED=$((TOTAL_PASSED + PASSED))
  TOTAL_FAILED=$((TOTAL_FAILED + FAILED))
  TOTAL_TESTS=$((TOTAL_TESTS + PASSED + FAILED + SKIPPED))
  
  echo "{\"passed\": $PASSED, \"failed\": $FAILED, \"skipped\": $SKIPPED},"
done

DURATION=$(($(date +%s) - START_TIME))

# 6. Veredicto final
echo "\"summary\": {"
echo "  \"total_tests\": $TOTAL_TESTS,"
echo "  \"passed\": $TOTAL_PASSED,"
echo "  \"failed\": $TOTAL_FAILED,"
echo "  \"duration_seconds\": $DURATION,"
echo "  \"success\": $([ "$TOTAL_FAILED" -eq 0 ] && echo "true" || echo "false"),"
echo "  \"strategy\": \"$DECISION\","
echo "  \"erp_url\": \"$ERP_URL\""
echo "}"

echo '}}'
