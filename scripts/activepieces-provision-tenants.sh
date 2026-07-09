#!/bin/bash
# ════════════════════════════════════════════════════════════════════════════
# Activepieces — Fase 4: Provisionar Projects multi-tenant
# ════════════════════════════════════════════════════════════════════════════
# Crea Projects en Activepieces que corresponden a los tenants del ERP.
# Idempotente: si un Project ya existe, no falla.
#
# Prerrequisitos:
#   - FASE 1+2+3 completas (containers corriendo, subdominio público, Cloudflare Access)
#   - Al menos 1 signup en Activepieces (crea el Platform Admin)
#   - AP_API_KEY obtenido en: Platform Settings → API Keys → Generate API Key
#   - Variable ACTIVEPIECES_URL apuntando al subdominio (ej: https://activepieces.xtremediagnostics.com)
#
# Uso:
#   bash scripts/activepieces-provision-tenants.sh
#
# Output:
#   - 2 Projects creados (T1 Xtreme Diagnostics + T2 Quantum Solar)
#   - Owner invitado como ADMIN a cada Project
#   - El owner recibe email con link de invitación
# ════════════════════════════════════════════════════════════════════════════

set -euo pipefail

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
log()  { echo -e "${GREEN}[+]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }
err()  { echo -e "${RED}[x]${NC} $1"; exit 1; }

# ── Cargar .env ──
[ -f .env ] || err "No se encontró .env. Ejecutar desde la raíz del proyecto."
set -a; . ./.env; set +a

# ── Auto-detect ACTIVEPIECES_URL si no está seteada ──
if [ -z "${ACTIVEPIECES_URL:-}" ]; then
  if [ -n "${AP_FRONTEND_URL:-}" ]; then
    ACTIVEPIECES_URL="$AP_FRONTEND_URL"
    log "Usando AP_FRONTEND_URL=$ACTIVEPIECES_URL"
  else
    err "Definir ACTIVEPIECES_URL o AP_FRONTEND_URL en .env"
  fi
fi

# ── Validar AP_API_KEY ──
if [ -z "${AP_API_KEY:-}" ] || [ "$AP_API_KEY" = "CHANGE_ME_RUN_openssl_rand_hex_32" ]; then
  err "AP_API_KEY no configurado. Obtener en: https://$AP_FRONTEND_URL/platform/settings/api-keys"
fi

# ── Definir tenants (FUENTE DE VERDAD — sincronizar con src/apps/SuperAdmin) ──
# Formato: externalProjectId|displayName|ownerEmail
TENANTS=(
  "tenant_1_xtreme|[T1] Xtreme Diagnostics|tecshopmty@gmail.com"
  "tenant_2_solar|[T2] Quantum Solar|admin@quantumsolar.com"
)

API_BASE="$ACTIVEPIECES_URL/api/v1"
AUTH_HEADER="Authorization: Bearer $AP_API_KEY"

# ── Verificar conexión ──
log "Verificando conexión a $ACTIVEPIECES_URL..."
if ! curl -sf -H "$AUTH_HEADER" "$API_BASE/users" > /dev/null; then
  err "No se puede conectar. Verifica:
  1. AP_API_KEY correcto
  2. ACTIVEPIECES_URL accesible
  3. Has completado el signup del Platform Admin"
fi
log "  ✅ Conexión OK"

# ── Listar Projects existentes ──
log "Listando Projects existentes..."
EXISTING=$(curl -sf -H "$AUTH_HEADER" "$API_BASE/projects" | python3 -c "
import sys, json
try:
  data = json.load(sys.stdin)
  print(' '.join(p.get('externalProjectId', '') for p in data.get('data', [])))
except Exception as e:
  print('')
")
log "  Existentes: $EXISTING"

# ── Crear cada tenant ──
created=0
skipped=0
failed=0
invited=0

IFS='|'
for tenant_line in "${TENANTS[@]}"; do
  read -r external_id display_name owner_email <<< "$tenant_line"
  IFS='|'

  log "Proyecto: $display_name ($external_id)..."

  if echo "$EXISTING" | grep -qw "$external_id"; then
    warn "  Ya existe — skip"
    skipped=$((skipped + 1))
    continue
  fi

  response=$(curl -s -w "\n%{http_code}" -X POST "$API_BASE/projects" \
    -H "$AUTH_HEADER" \
    -H "Content-Type: application/json" \
    -d "$(python3 -c "
import json
print(json.dumps({
  'displayName': '$display_name',
  'externalProjectId': '$external_id',
  'ownerEmail': '$owner_email'
}))
")")

  http_code=$(echo "$response" | tail -1)
  body=$(echo "$response" | head -n -1)

  if [ "$http_code" -ge 200 ] && [ "$http_code" -lt 300 ]; then
    log "  ✅ Project creado (HTTP $http_code)"
    created=$((created + 1))

    # Invitar al owner
    project_id=$(echo "$body" | python3 -c "import sys, json; print(json.load(sys.stdin).get('id', ''))" 2>/dev/null || echo "")
    if [ -n "$project_id" ]; then
      invite_resp=$(curl -s -w "\n%{http_code}" -X POST "$API_BASE/projects/$project_id/users/invite" \
        -H "$AUTH_HEADER" \
        -H "Content-Type: application/json" \
        -d "$(python3 -c "import json; print(json.dumps({'email': '$owner_email', 'role': 'ADMIN'}))")" 2>&1)
      invite_code=$(echo "$invite_resp" | tail -1)
      if [ "$invite_code" -ge 200 ] && [ "$invite_code" -lt 300 ]; then
        log "  ✅ Invitación enviada a $owner_email"
        invited=$((invited + 1))
      else
        warn "  ⚠️  Invitación falló (HTTP $invite_code): $(echo "$invite_resp" | head -n -1)"
      fi
    fi
  else
    err "  ❌ Error creando Project (HTTP $http_code): $body"
    failed=$((failed + 1))
  fi
done

echo ""
echo "════════════════════════════════════════════════════════════════"
echo " Resumen:"
echo "   ✅ Creados:    $created"
echo "   📧 Invitados:  $invited"
echo "   ⏭️  Skipped:   $skipped (ya existían)"
echo "   ❌ Fallidos:   $failed"
echo "════════════════════════════════════════════════════════════════"

[ "$failed" -gt 0 ] && exit 1
log "FASE 4 completa. Owners deben revisar su email para aceptar invitaciones."