#!/bin/bash
# ════════════════════════════════════════════════════════════════════════════
# Activepieces — Post-deploy verification script
# ════════════════════════════════════════════════════════════════════════════
# Ejecutar DESPUÉS de hacer push a main y de que Dokploy haya redeployado.
# Verifica que el stack Activepieces está healthy y accesible.
#
# Uso:
#   bash scripts/activepieces-verify.sh
#
# Requisitos:
#   - docker access (vía ModoDios bridge o local)
#   - curl
# ════════════════════════════════════════════════════════════════════════════

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

pass() { echo -e "${GREEN}✅ $1${NC}"; }
fail() { echo -e "${RED}❌ $1${NC}"; exit 1; }
warn() { echo -e "${YELLOW}⚠️  $1${NC}"; }

echo "════════════════════════════════════════════════════════════════"
echo " Activepieces Post-Deploy Verification"
echo "════════════════════════════════════════════════════════════════"
echo ""

# ── 1. Containers running ──
echo "─── 1. Containers ───"
for svc in activepieces-app activepieces-worker activepieces-redis; do
  status=$(docker inspect --format='{{.State.Status}}' "$svc" 2>/dev/null || echo "NOT_FOUND")
  if [ "$status" = "running" ]; then
    pass "$svc: running"
  else
    fail "$svc: $status"
  fi
done

# ── 2. Workers replicas ──
echo ""
echo "─── 2. Workers replicas ───"
worker_count=$(docker ps --filter "label=com.docker.compose.service=activepieces-worker" --format '{{.Names}}' | wc -l)
if [ "$worker_count" -ge 2 ]; then
  pass "activepieces-worker replicas: $worker_count"
else
  warn "activepieces-worker replicas: $worker_count (esperado >= 2)"
fi

# ── 3. Health endpoints ──
echo ""
echo "─── 3. Health endpoints ───"
if curl -sf http://activepieces-app:8080/api/v1/flags > /dev/null 2>&1; then
  pass "API /api/v1/flags: OK"
else
  fail "API /api/v1/flags: no responde"
fi

if curl -sf http://activepieces-app:8080/ -o /dev/null; then
  pass "UI root /: OK"
else
  warn "UI root /: no responde (puede ser que aún esté arrancando)"
fi

# ── 4. Schema en postgres ──
echo ""
echo "─── 4. PostgreSQL schema ───"
schemas=$(docker exec postgres-db psql -U postgres -d postgres -t -c "\dn" 2>/dev/null | grep -c "activepieces" || echo "0")
if [ "$schemas" -ge 1 ]; then
  pass "Schema 'activepieces' existe"
else
  warn "Schema 'activepieces' NO existe. Ejecutar:"
  echo "    docker exec -i postgres-db psql -U postgres -d postgres < scripts/activepieces-init-schema.sql"
fi

# ── 5. Tablas AP en schema ──
echo ""
echo "─── 5. Activepieces tables ───"
tables=$(docker exec postgres-db psql -U postgres -d postgres -t -c "
  SELECT count(*) FROM information_schema.tables
  WHERE table_schema = 'activepieces';
" 2>/dev/null | tr -d ' ' || echo "0")
if [ "$tables" -ge 5 ]; then
  pass "Tablas AP en schema: $tables"
else
  warn "Tablas AP: $tables (esperado ~20; el container aún está inicializando)"
fi

# ── 6. Redis ──
echo ""
echo "─── 6. Redis ───"
if docker exec activepieces-redis redis-cli ping 2>/dev/null | grep -q "PONG"; then
  pass "Redis ping: PONG"
else
  fail "Redis: no responde"
fi

# ── 7. Subdominio público (Fase 2) ──
echo ""
echo "─── 7. Public domain (Fase 2) ───"
public_domain="https://activepieces.xtremediagnostics.com"
http_code=$(curl -sk -o /dev/null -w '%{http_code}' "$public_domain" 2>/dev/null || echo "ERR")
if [ "$http_code" = "200" ]; then
  pass "Public domain OK: $public_domain"
elif [ "$http_code" = "404" ] || [ "$http_code" = "502" ] || [ "$http_code" = "503" ]; then
  warn "Public domain $http_code — Fase 2 pendiente. Verificar .cloudflared/config.yml"
else
  warn "Public domain $http_code (puede ser Fase 2 pendiente)"
fi

# ── 8. Logs check (errores recientes) ──
echo ""
echo "─── 8. Errores recientes en logs ───"
err_count=$(docker logs activepieces-app --since 5m 2>&1 | grep -ciE "(error|fatal|exception)" || echo "0")
if [ "$err_count" -gt 10 ]; then
  warn "$err_count errores en últimos 5min. Revisar:"
  echo "    docker logs activepieces-app --tail 100"
else
  pass "Errores recientes: $err_count (OK)"
fi

echo ""
echo "════════════════════════════════════════════════════════════════"
echo " Verificación completa. Si todos los ✅: FASE 1 lista."
echo "════════════════════════════════════════════════════════════════"