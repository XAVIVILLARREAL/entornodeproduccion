#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
# test-infra.sh — Verificación de infraestructura
# Docker, nginx, puertos, certificados
# ═══════════════════════════════════════════════════════════════
set -euo pipefail
CDIR="$(cd "$(dirname "$0")/.." && pwd)"
PASS=0; FAIL=0

check() { local label="$1"; shift; if "$@" >/dev/null 2>&1; then echo "  ✅ $label"; ((PASS++)); else echo "  ❌ $label"; ((FAIL++)); fi; }

echo "🏗️  INFRASTRUCTURE TESTS"
echo ""

echo "── Docker ──"
check "docker daemon corre" docker info
check "erp-app contenedor up" docker ps --filter name=erp-app --format '{{.Names}}' | grep -q .
check "postgrest contenedor up" docker ps --filter name=postgrest --format '{{.Names}}' | grep -q .
check "postgres contenedor up" docker ps --filter name=postgres --format '{{.Names}}' | grep -q .
check "minio contenedor up" docker ps --filter name=minio --format '{{.Names}}' | grep -q .
check "cloudflared contenedor up" docker ps --filter name=cloudflared --format '{{.Names}}' | grep -q .

echo ""
echo "── Puertos ──"
check "puerto 5010 (ERP) escucha" timeout 3 bash -c 'echo >/dev/tcp/localhost/5010' 2>/dev/null
check "puerto 3000 (PostgREST) escucha" timeout 3 bash -c 'echo >/dev/tcp/localhost/3000' 2>/dev/null
check "puerto 9000 (MinIO) escucha" timeout 3 bash -c 'echo >/dev/tcp/localhost/9000' 2>/dev/null

echo ""
echo "── nginx ──"
check "nginx.conf sintaxis válida" docker exec erp-app nginx -t 2>/dev/null || true

echo ""
echo "── Cloudflare ──"
check "HTTPS responde 200" curl -sI -o /dev/null -w '%{http_code}' https://erp-local.xtremediagnostics.com 2>/dev/null | grep -q 200
check "certificado SSL válido" echo | openssl s_client -connect erp-local.xtremediagnostics.com:443 -servername erp-local.xtremediagnostics.com 2>/dev/null | openssl x509 -noout -dates 2>/dev/null | grep -q 'notAfter'

echo ""
echo "═════════════════════════════"
echo "  ✅ $PASS passed  ❌ $FAIL failed"
echo "═════════════════════════════"
[[ $FAIL -eq 0 ]]
