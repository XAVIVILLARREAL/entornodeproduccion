#!/bin/bash
# ════════════════════════════════════════════════════════════════════════════
# Activepieces — Pre-deploy secrets generator
# ════════════════════════════════════════════════════════════════════════════
# Genera los secrets requeridos por Activepieces y los imprime para añadirlos
# al archivo .env (privado). NO commitea nada.
#
# Uso:
#   bash scripts/activepieces-generate-secrets.sh
#
# Output: imprime 3 líneas para copiar a .env:
#   AP_ENCRYPTION_KEY=...
#   AP_JWT_SECRET=...
#   AP_API_KEY=...
# ════════════════════════════════════════════════════════════════════════════

set -euo pipefail

echo "════════════════════════════════════════════════════════════════"
echo " Activepieces Secrets Generator"
echo "════════════════════════════════════════════════════════════════"
echo ""
echo "Copia estas 4 líneas a tu .env (NO a .env.example):"
echo ""

echo "# Activepieces secrets ($(date +%Y-%m-%d))"
echo "AP_ENCRYPTION_KEY=$(openssl rand -hex 16)"
echo "AP_JWT_SECRET=$(openssl rand -hex 32)"
echo "AP_API_KEY=$(openssl rand -hex 32)"
echo "AP_FRONTEND_URL=https://activepieces.xtremediagnostics.com"
echo ""
echo "════════════════════════════════════════════════════════════════"
echo "NOTAS:"
echo "  • AP_ENCRYPTION_KEY: 32 hex chars (16 bytes) — cifra connections"
echo "  • AP_JWT_SECRET:     64 hex chars (32 bytes) — firma tokens"
echo "  • AP_API_KEY:        para Admin API (Fase 4 multi-tenant scripts)"
echo ""
echo "⚠️  Si rotas AP_ENCRYPTION_KEY, todas las connections dejan de funcionar"
echo "    (los credenciales encriptados se vuelven ilegibles)."
echo ""
echo "⚠️  Si rotas AP_JWT_SECRET, todos los usuarios quedan deslogueados."
echo "════════════════════════════════════════════════════════════════"