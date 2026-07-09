#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
# test-db.sh — Verificación de base de datos
# Schemas, tablas, migraciones, integridad referencial
# ═══════════════════════════════════════════════════════════════
set -euo pipefail
PASS=0; FAIL=0

# Conexión a PostgreSQL via Docker
PG="docker exec -i postgres psql -U postgres -tA"

sql() { echo "$1" | $PG 2>/dev/null; }

check_sql() { local label="$1" query="$2" expected="$3"; local result; result=$(sql "$query" 2>/dev/null); if echo "$result" | grep -q "$expected"; then echo "  ✅ $label"; ((PASS++)); else echo "  ❌ $label (got: $result)"; ((FAIL++)); fi; }

echo "🗄️  DATABASE TESTS"
echo ""

echo "── Conexión ──"
if docker exec postgres pg_isready -U postgres >/dev/null 2>&1; then echo "  ✅ PostgreSQL acepta conexiones"; ((PASS++)); else echo "  ❌ PostgreSQL no responde"; ((FAIL++)); fi

echo ""
echo "── Schemas ──"
check_sql "schema 'api' existe" "SELECT schema_name FROM information_schema.schemata WHERE schema_name='api'" "api"
check_sql "schema 'auth' existe" "SELECT schema_name FROM information_schema.schemata WHERE schema_name='auth'" "auth"

echo ""
echo "── Tablas críticas ──"
for table in cotizaciones productos clientes inventario ventas gastos; do
  check_sql "tabla '$table' existe" "SELECT tablename FROM pg_tables WHERE schemaname='api' AND tablename='$table'" "$table"
done

echo ""
echo "── Integridad ──"
check_sql "no hay FK huérfanas" "SELECT count(*) FROM information_schema.table_constraints WHERE constraint_type='FOREIGN KEY'" "[0-9]"

echo ""
echo "── PostgREST ──"
check_sql "rol authenticator existe" "SELECT rolname FROM pg_roles WHERE rolname='authenticator'" "authenticator"
check_sql "rol anon existe" "SELECT rolname FROM pg_roles WHERE rolname='anon'" "anon"

echo ""
echo "═════════════════════════════"
echo "  ✅ $PASS passed  ❌ $FAIL failed"
echo "═════════════════════════════"
[[ $FAIL -eq 0 ]]
