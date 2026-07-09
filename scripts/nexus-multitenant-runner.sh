#!/usr/bin/env bash
# ============================================================
# nexus_scraper_v5.sh — Runner Multi-Tenant
# ============================================================
# Ejecuta el scraper para cada tenant activo secuencialmente.
#
# Uso:
#   ./nexus_scraper_v5.sh              # Todos los tenants
#   TENANT_ID=2 ./nexus_scraper_v5.sh  # Solo Tenant 2
# ============================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRAPER="${SCRIPT_DIR}/nexus_scraper_v5.py"
POSTGREST_URL="${POSTGREST_URL:-http://postgrest:3000}"

echo "============================================================"
echo " Nexus Scraper v5 — Multi-Tenant Runner"
echo "============================================================"
echo " PostgREST: ${POSTGREST_URL}"
echo ""

if [ -n "${TENANT_ID}" ]; then
    # Ejecutar para un tenant específico
    echo "[RUN] Tenant ${TENANT_ID} (manual)"
    TENANT_ID="${TENANT_ID}" POSTGREST_URL="${POSTGREST_URL}" python3 "${SCRAPER}"
else
    # Obtener tenants activos con bot_nexus_enabled=true
    echo "[INFO] Buscando tenants activos..."
    
    TENANTS=$(curl -s "${POSTGREST_URL}/configuracion?select=tenant_id&clave=eq.bot_nexus_enabled&valor=eq.true" \
        -H "Content-Type: application/json")
    
    # Extraer tenant_ids únicos
    TENANT_IDS=$(echo "${TENANTS}" | python3 -c "
import sys, json
try:
    data = json.load(sys.stdin)
    ids = sorted(set(row['tenant_id'] for row in data))
    print(' '.join(ids))
except:
    print('1')
")
    
    echo "[INFO] Tenants activos: ${TENANT_IDS}"
    echo ""
    
    for TID in ${TENANT_IDS}; do
        echo "────────────────────────────────────────────────────────────"
        echo " [TENANT ${TID}]"
        echo "────────────────────────────────────────────────────────────"
        TENANT_ID="${TID}" POSTGREST_URL="${POSTGREST_URL}" python3 "${SCRAPER}"
        echo ""
        sleep 2
    done
fi

echo ""
echo "============================================================"
echo " Fin del ciclo multi-tenant"
echo "============================================================"
