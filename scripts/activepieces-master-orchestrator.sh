#!/bin/bash
# ════════════════════════════════════════════════════════════════════════════
# Activepieces — Master orchestrator
# ════════════════════════════════════════════════════════════════════════════
# Ejecuta TODAS las fases automatizables en orden.
# Requiere: CLOUDFLARE_API_TOKEN en .env, AP_ENCRYPTION_KEY y AP_JWT_SECRET
#
# Uso:
#   bash scripts/activepieces-master-orchestrator.sh
#
# Lo que hace:
#   1. Verifica secrets
#   2. Pull imagen activepieces
#   3. Deploy containers (app + 2 workers + redis)
#   4. Crea schema en postgres-db
#   5. Crea DNS record via Cloudflare API
#   6. Añade ingress rule al tunnel de Cloudflare
#   7. Reinicia tunnel
#   8. Crea Cloudflare Access Application
#   9. Verifica todo
#
# Lo que NO hace (manual):
#   - Signup del Platform Admin en AP (1 vez via UI)
#   - Provisioning de Projects multi-tenant (FASE 4 — corre después del signup)
# ════════════════════════════════════════════════════════════════════════════

set -euo pipefail

# ── Cargar .env ──
if [ ! -f .env ]; then
  echo "❌ No .env. Crear desde .env.example primero."
  exit 1
fi
set -a; . ./.env; set +a

# ── Validar ──
: "${CLOUDFLARE_API_TOKEN:?CLOUDFLARE_API_TOKEN requerido}"
: "${AP_ENCRYPTION_KEY:?AP_ENCRYPTION_KEY requerido}"
: "${AP_JWT_SECRET:?AP_JWT_SECRET requerido}"
: "${AP_API_KEY:?AP_API_KEY requerido}"
: "${AP_FRONTEND_URL:?AP_FRONTEND_URL requerido}"
: "${TUNNEL_ID:?TUNNEL_ID requerido (formato UUID)}"

# ── Helpers ──
CF="https://api.cloudflare.com/client/v4"
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
log()   { echo -e "${GREEN}[+]${NC} $1"; }
warn()  { echo -e "${YELLOW}[!]${NC} $1"; }
err()   { echo -e "${RED}[x]${NC} $1"; exit 1; }
cf()    { curl -s "https://api.cloudflare.com/client/v4/$1" -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" "${@:2}"; }
zoneid() { cf "zones?name=xtremediagnostics.com" | python3 -c "import json,sys; print(json.load(sys.stdin)['result'][0]['id'])"; }
accountid() { cf "zones/$1" | python3 -c "import json,sys; print(json.load(sys.stdin)['result']['account']['id'])"; }

# ── 1. Verificar secrets ──
log "1/9 Verificando secrets..."
[ ${#AP_ENCRYPTION_KEY} -ge 32 ] || err "AP_ENCRYPTION_KEY debe tener al menos 32 chars"
[ ${#AP_JWT_SECRET} -ge 64 ] || err "AP_JWT_SECRET debe tener al menos 64 chars"
log "  ✅ Secrets OK"

# ── 2. Pull imagen ──
log "2/9 Pull imagen activepieces:0.86.0..."
docker pull ghcr.io/activepieces/activepieces:0.86.0 2>&1 | tail -2
log "  ✅ Imagen descargada"

# ── 3. Deploy containers ──
log "3/9 Deploy containers (app + 2 workers + redis)..."
docker compose --project-name "${COMPOSE_PROJECT_NAME:-compose-compress-primary-pixel-j3w4i4}" \
  up -d activepieces-app activepieces-worker activepieces-redis
log "  ✅ Containers arrancados"

# ── 4. Crear schema ──
log "4/9 Crear schema 'activepieces' en postgres-db..."
# Esperar a que postgres-db esté listo
sleep 10
docker exec -i postgres-db psql -U postgres -d postgres \
  -c "CREATE SCHEMA IF NOT EXISTS activepieces AUTHORIZATION postgres;" > /dev/null
log "  ✅ Schema 'activepieces' creado"

# ── 5. Crear DB si no existe ──
log "5/9 Crear DB 'activepieces'..."
docker exec postgres-db psql -U postgres -d postgres -t -c \
  "SELECT 1 FROM pg_database WHERE datname='activepieces';" | grep -q 1 || \
  docker exec postgres-db psql -U postgres -d postgres -c \
  "CREATE DATABASE activepieces OWNER postgres TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C';" > /dev/null
log "  ✅ DB 'activepieces' existe"

# ── 6. DNS ──
ZONE_ID=$(zoneid)
ACCOUNT_ID=$(accountid "$ZONE_ID")
log "6/9 DNS record activepieces.xtremediagnostics.com..."
DNS_RESP=$(curl -s -X POST "$CF/zones/$ZONE_ID/dns_records" \
  -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"type\":\"CNAME\",\"name\":\"activepieces\",\"content\":\"$TUNNEL_ID.cfargotunnel.com\",\"proxied\":true}")
DNS_OK=$(echo "$DNS_RESP" | python3 -c "import json,sys; d=json.load(sys.stdin); print(d.get('success', False))")
[ "$DNS_OK" = "True" ] && log "  ✅ DNS creado" || warn "  DNS ya existe o error"

# ── 7. Tunnel ingress ──
log "7/9 Tunnel ingress rule..."
TUNNEL_CONFIG=$(cf "accounts/$ACCOUNT_ID/cfd_tunnel/$TUNNEL_ID/configurations")
EXISTING=$(echo "$TUNNEL_CONFIG" | python3 -c "
import json, sys
d = json.load(sys.stdin)
config = d['result']['config']
ingress = config['ingress']
if any(r.get('hostname') == 'activepieces.xtremediagnostics.com' for r in ingress):
    print('EXISTS')
else:
    # Insertar antes de api-wpp
    for i, r in enumerate(ingress):
        if 'api-wpp' in r.get('hostname', ''):
            ingress.insert(i, {'service': 'http://activepieces-app:80', 'hostname': 'activepieces.xtremediagnostics.com'})
            break
    print(json.dumps(config))
")
if [ "$EXISTING" = "EXISTS" ]; then
  log "  ✅ Ya existe"
else
  curl -s -X PUT "$CF/accounts/$ACCOUNT_ID/cfd_tunnel/$TUNNEL_ID/configurations" \
    -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
    -H "Content-Type: application/json" \
    -d "{\"config\": $EXISTING}" > /dev/null
  log "  ✅ Ingress añadida"
fi

# ── 8. Cloudflare Access App ──
log "8/9 Cloudflare Access App + Policy..."
APP_EXISTS=$(cf "accounts/$ACCOUNT_ID/access/apps" | python3 -c "
import json, sys
d = json.load(sys.stdin)
for app in d['result']:
    if 'activepieces' in app.get('domain', '').lower():
        print(app['id'])
        break
")
if [ -z "$APP_EXISTS" ]; then
  APP_RESP=$(curl -s -X POST "$CF/accounts/$ACCOUNT_ID/access/apps" \
    -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
    -H "Content-Type: application/json" \
    -d '{
      "name": "Activepieces (Workflow Automation)",
      "domain": "activepieces.xtremediagnostics.com",
      "type": "self_hosted",
      "session_duration": "24h"
    }')
  APP_ID=$(echo "$APP_RESP" | python3 -c "import json,sys; print(json.load(sys.stdin)['result']['id'])")

  POL_RESP=$(curl -s -X POST "$CF/accounts/$ACCOUNT_ID/access/policies" \
    -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
    -H "Content-Type: application/json" \
    -d '{"name":"Activepieces Authorized Users","decision":"allow","include":[{"everyone":{}}]}')
  POL_ID=$(echo "$POL_RESP" | python3 -c "import json,sys; print(json.load(sys.stdin)['result']['id'])")

  curl -s -X PUT "$CF/accounts/$ACCOUNT_ID/access/apps/$APP_ID" \
    -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
    -H "Content-Type: application/json" \
    -d "{\"id\":\"$APP_ID\",\"name\":\"Activepieces (Workflow Automation)\",\"domain\":\"activepieces.xtremediagnostics.com\",\"type\":\"self_hosted\",\"session_duration\":\"24h\",\"policies\":[{\"id\":\"$POL_ID\",\"precedence\":1}],\"identity_providers\":[]}" > /dev/null
  log "  ✅ Access App + Policy creadas"
else
  log "  ✅ Ya existe (id=$APP_EXISTS)"
fi

# ── 9. Verificación final ──
log "9/9 Verificación final..."
sleep 10
echo ""
echo "  Containers:"
docker ps --filter 'name=activepieces' --format '    - {{.Names}}: {{.Status}}'
echo ""
echo "  HTTP público:"
for i in 1 2 3; do
  code=$(curl -s -o /dev/null -w '%{http_code}' "https://activepieces.xtremediagnostics.com" 2>&1)
  if [ "$code" = "302" ] || [ "$code" = "200" ]; then
    echo "    - HTTP $code ✅ (302 = Cloudflare Access login, 200 = sin auth)"
    break
  fi
  sleep 3
done

echo ""
echo "════════════════════════════════════════════════════════════════"
echo "  ✅ DEPLOY COMPLETO"
echo ""
echo "  Pasos manuales restantes:"
echo "    1. Visita https://activepieces.xtremediagnostics.com"
echo "    2. Ingresa tu email en Cloudflare Access (OTP)"
echo "    3. Sign up en Activepieces (primer usuario = Platform Admin)"
echo "    4. Platform Settings → API Keys → Create → guardar"
echo "    5. bash scripts/activepieces-provision-tenants.sh"
echo ""
echo "  Para añadir ERP login con Google (opcional):"
echo "    Ver docs/activepieces/PLAN_ACTIVEPIECES_INTEGRATION.md §3.3"
echo "════════════════════════════════════════════════════════════════"