#!/bin/sh
# entrypoint-runtime-patches.sh
# Aplica parches al contenedor Chatwoot en RUNTIME (no rebuild)
# Idempotente: se ejecuta en cada arranque, pero solo cambia si no está parcheado

set -e

echo "[ERP Runtime Patches] Verificando parches..."

# 1. Patch session_store.rb: same_site :lax → :none
SESSION_FILE="/app/config/initializers/session_store.rb"
if [ -f "$SESSION_FILE" ] && grep -q "same_site: :lax" "$SESSION_FILE"; then
  echo "[Patch] Aplicando same_site: :none..."
  sed -i 's/same_site: :lax/same_site: :none/' "$SESSION_FILE"
fi

# 2. Bridge bundles: montar o copiar
if [ -f /mnt/erp-bridge/erp-bridge.js ]; then
  echo "[Bridge] Copiando desde /mnt/erp-bridge..."
  mkdir -p /app/public/erp-bridge
  cp -r /mnt/erp-bridge/* /app/public/erp-bridge/ 2>/dev/null || true
elif [ -f /tmp/erp-bridge/erp-bridge.js ]; then
  echo "[Bridge] Copiando desde /tmp/erp-bridge..."
  mkdir -p /app/public/erp-bridge
  cp -r /tmp/erp-bridge/* /app/public/erp-bridge/ 2>/dev/null || true
fi

# 3. Layout ERB
if [ -f /mnt/vueapp.html.erb ] || [ -f /tmp/vueapp.html.erb ]; then
  echo "[Layout] Reemplazando vueapp.html.erb..."
  SRC=/mnt/vueapp.html.erb
  [ ! -f "$SRC" ] && SRC=/tmp/vueapp.html.erb
  cp "$SRC" /app/app/views/layouts/vueapp.html.erb
fi

echo "[ERP Runtime Patches] ✓ Listo"
