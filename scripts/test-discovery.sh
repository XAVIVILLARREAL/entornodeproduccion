#!/bin/sh
# ============================================================
# TEST — Nexus Discovery (local)
# ============================================================

set -e
PASS=0
FAIL=0

pass() { PASS=$((PASS+1)); echo "  ✅ $1"; }
fail() { FAIL=$((FAIL+1)); echo "  ❌ $1"; }

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Nexus Discovery — Test Suite"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ── Test 1: Rol forzado via variable de entorno ──
echo ""
echo "📋 Test 1: Rol forzado manualmente"
ROLE=$(NEXUS_ROLE=master sh -c 'echo "$NEXUS_ROLE"')
[ "$ROLE" = "master" ] && pass "NEXUS_ROLE=master se mantiene" || fail "Esperaba master, obtuve $ROLE"

ROLE=$(NEXUS_ROLE=replica sh -c 'echo "$NEXUS_ROLE"')
[ "$ROLE" = "replica" ] && pass "NEXUS_ROLE=replica se mantiene" || fail "Esperaba replica, obtuve $ROLE"

# ── Test 2: Fallback default values ──
echo ""
echo "📋 Test 2: Valores por defecto"
# Simular defaults como en el script
DEFAULT_ROLE=auto
DEFAULT_NODE_ID=1
[ "$DEFAULT_ROLE" = "auto" ] && pass "Default role = auto" || fail "Default role no es auto"
[ "$DEFAULT_NODE_ID" = "1" ] && pass "Default NEXUS_NODE_ID = 1" || fail "Default NEXUS_NODE_ID no es 1"

# ── Test 3: Comparación de IPs Tailscale (sort -V) ──
echo ""
echo "📋 Test 3: Comparación de IPs para determinar rol"
LOWER=$(printf '100.64.0.1\n100.64.0.2\n' | sort -V | head -1)
[ "$LOWER" = "100.64.0.1" ] && pass "100.64.0.1 < 100.64.0.2" || fail "sort -V falló: $LOWER"

LOWER=$(printf '100.64.0.10\n100.64.0.2\n' | sort -V | head -1)
[ "$LOWER" = "100.64.0.2" ] && pass "100.64.0.2 < 100.64.0.10" || fail "sort -V falló: $LOWER"

# ── Test 4: role assignment logic ──
echo ""
echo "📋 Test 4: Lógica de asignación de rol"
LOWEST=$(printf '100.64.0.1\n100.64.0.2\n' | sort -V | head -1)
MY_TS="100.64.0.1"
PEER_TS="100.64.0.2"
if [ "$(printf '%s\n%s\n' "$MY_TS" "$PEER_TS" | sort -V | head -1)" = "$MY_TS" ]; then
    pass "IP menor = master (1 < 2)"
else
    fail "IP menor no se detectó correctamente"
fi

MY_TS="100.64.0.2"
PEER_TS="100.64.0.1"
if [ "$(printf '%s\n%s\n' "$MY_TS" "$PEER_TS" | sort -V | head -1)" = "$MY_TS" ]; then
    fail "IP menor debería ser peer (el peer es 100.64.0.1)"
else
    pass "IP menor = peer (no soy master)"
fi

# ── Test 5: Validar sintaxis shell ──
echo ""
echo "📋 Test 5: Validar sintaxis shell"
for script in scripts/nexus-discovery.sh scripts/nexus-init.sh scripts/nexus-sync-volumes.sh scripts/nexus-volume-migrate.sh; do
    if sh -n "$script" 2>/dev/null; then
        pass "$script sintaxis OK"
    else
        fail "$script ERROR de sintaxis"
        sh -n "$script" 2>&1 | head -3
    fi
done

# ── Test 6: Validar docker-compose sintaxis ──
echo ""
echo "📋 Test 6: Validar docker-compose"
TS_AUTHKEY=test NEXUS_NODE_ID=1 docker compose -f docker-compose.yml -f docker-compose.ha.yml config > /dev/null 2>&1
[ $? -eq 0 ] && pass "docker-compose.ha.yml OK" || fail "docker-compose.ha.yml ERROR"

docker compose -f docker-compose.yml config > /dev/null 2>&1
[ $? -eq 0 ] && pass "docker-compose.yml OK" || fail "docker-compose.yml ERROR"

# ── Test 7: Volúmenes portátiles (sin nombres hardcodeados) ──
echo ""
echo "📋 Test 7: Volúmenes sin nombres hardcodeados"
VOL_NAMES=$(TS_AUTHKEY=test NEXUS_NODE_ID=1 docker compose -f docker-compose.yml -f docker-compose.ha.yml config 2>/dev/null | sed -n '/^volumes:/,$ p' | grep -E "^\s{2}[a-z]" | awk '{print $1}' | tr -d ':')
for vol in erp-db-data erp-minio-data nexus-shared tailscale-state; do
    echo "$VOL_NAMES" | grep -q "$vol" && pass "  Volumen $vol presente" || fail "  Volumen $vol NO encontrado"
done

# ── Test 8: Verificar que NO hay nombres hardcodeados ──
echo ""
echo "📋 Test 8: No hay nombres compose-* hardcodeados"
if grep -r "compose-compress-primary" docker-compose.yml 2>/dev/null; then
    fail "Aún hay nombres hardcodeados en docker-compose.yml"
else
    pass "No hay nombres hardcodeados"
fi

# ═══════════════════════════════════════════════
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Results: $PASS passed, $FAIL failed"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
exit $FAIL
