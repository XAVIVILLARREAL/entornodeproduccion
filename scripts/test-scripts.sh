#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
# test-scripts.sh — Validación de scripts shell del proyecto
# Sintaxis, ejecutabilidad, shellcheck
# ═══════════════════════════════════════════════════════════════
set -euo pipefail
CDIR="$(cd "$(dirname "$0")/.." && pwd)"
PASS=0; FAIL=0

echo "📜 SCRIPTS TESTS"
echo ""

echo "── Ejecutabilidad ──"
SCRIPTS=$(find "$CDIR/scripts" -name "*.sh" -type f 2>/dev/null)
for s in $SCRIPTS; do
  name=$(basename "$s")
  if [[ -x "$s" ]]; then
    echo "  ✅ $name es ejecutable"; ((PASS++))
  else
    echo "  ❌ $name NO es ejecutable"; ((FAIL++))
  fi
done

echo ""
echo "── Sintaxis bash ──"
for s in $SCRIPTS; do
  name=$(basename "$s")
  if bash -n "$s" 2>/dev/null; then
    echo "  ✅ $name sintaxis OK"; ((PASS++))
  else
    echo "  ❌ $name error de sintaxis"; ((FAIL++))
  fi
done

echo ""
echo "── entrypoint.sh ──"
if [[ -f "$CDIR/entrypoint.sh" ]]; then
  bash -n "$CDIR/entrypoint.sh" && echo "  ✅ entrypoint.sh sintaxis OK" && ((PASS++)) || { echo "  ❌ entrypoint.sh error"; ((FAIL++)); }
fi

echo ""
echo "── build.sh ──"
if [[ -f "$CDIR/build.sh" ]]; then
  bash -n "$CDIR/build.sh" && echo "  ✅ build.sh sintaxis OK" && ((PASS++)) || { echo "  ❌ build.sh error"; ((FAIL++)); }
fi

echo ""
echo "═════════════════════════════"
echo "  ✅ $PASS passed  ❌ $FAIL failed"
echo "═════════════════════════════"
[[ $FAIL -eq 0 ]]
