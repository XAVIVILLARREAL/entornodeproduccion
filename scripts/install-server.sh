#!/bin/sh
# ============================================================
# INSTALL ERP-MAIN (ejecutar como root en el servidor)
# ============================================================
# Este script instala Docker, clona el repo, configura .env
# y levanta el stack completo.
#
# Uso directo:
#   curl -sfL https://raw.githubusercontent.com/XAVIVILLARREAL/ERP-DOCKER-COMPOSE/main/scripts/install-server.sh | sh
# ============================================================

set -e

log() { echo "[$(date +%H:%M:%S)] $*"; }

echo ""
echo "=========================================="
echo "  ERP-MAIN — Server Installer"
echo "=========================================="
echo ""

# ── 1. Verificar root ──
if [ "$(id -u)" -ne 0 ]; then
    echo "❌ Este script debe ejecutarse como root"
    exit 1
fi

# ── 2. Detectar sistema ──
if command -v apt >/dev/null 2>&1; then
    PKG_MGR="apt"
elif command -v apk >/dev/null 2>&1; then
    PKG_MGR="apk"
else
    echo "❌ Solo Debian/Ubuntu/Alpine soportado"
    exit 1
fi

# ── 3. Instalar Docker si no existe ──
if ! command -v docker >/dev/null 2>&1; then
    log "📦 Instalando Docker..."
    if [ "$PKG_MGR" = "apt" ]; then
        # Proxmox fix: desactivar enterprise repos
        rm -f /etc/apt/sources.list.d/pve-enterprise.sources 2>/dev/null || true
        cat > /etc/apt/sources.list << EOF
deb http://download.proxmox.com/debian/pve trixie pve-no-subscription
deb http://deb.debian.org/debian trixie main contrib non-free
deb http://deb.debian.org/debian trixie-updates main contrib non-free
EOF
        apt update -qq
        apt install -y -qq docker.io docker-compose curl git
        systemctl start docker
    else
        apk add docker docker-compose curl git
        rc-update add docker boot
        service docker start
    fi
    log "✅ Docker instalado: $(docker --version)"
else
    log "✅ Docker ya instalado: $(docker --version)"
fi

# ── 4. Clonar repo si no existe ──
INSTALL_DIR="${INSTALL_DIR:-/opt/erp-main}"
if [ ! -d "$INSTALL_DIR" ]; then
    log "📦 Clonando repositorio..."
    cd /opt
    git clone --depth 1 https://github.com/XAVIVILLARREAL/ERP-DOCKER-COMPOSE.git erp-main
    log "✅ Repositorio clonado en $INSTALL_DIR"
else
    log "✅ Repositorio ya existe en $INSTALL_DIR"
    cd "$INSTALL_DIR"
    git pull --ff-only origin main 2>/dev/null && log "📦 Repositorio actualizado" || log "ℹ️ Usando versión existente"
fi

cd "$INSTALL_DIR"

# ── 5. Configurar .env (si no existe) ──
if [ ! -f .env ]; then
    log "📝 Creando .env desde .env.example..."
    cp .env.example .env 2>/dev/null || true
    # Variables por defecto
    cat > .env << 'ENVEOF'
# ── Producción ──
NODE_ENV=production
PORT=5010
TZ=America/Monterrey
POSTGRES_USER=postgres
POSTGRES_PASSWORD=postgres
POSTGRES_DB=postgres
PGRST_DB_ANON_ROLE=postgres
PGRST_JWT_SECRET=dev-secret-key-32-characters-local!!
PGRST_DB_SCHEMA=public
PGRST_HOST_PORT=3000
SUPABASE_URL=http://localhost:3000
LLM_API_KEY=sk-2543937d51a24139ba0a361bf742a8f0
LLM_BASE_URL=https://api.deepseek.com/v1
LLM_MODEL=deepseek-chat
EVOLUTION_API_KEY=dev-evolution-key
VITE_CHATWOOT_TOKEN=
CHATWOOT_API_TOKEN=
DEFAULT_LOCALE=es
MINIO_ROOT_USER=admin
MINIO_ROOT_PASSWORD=minio123
MINIO_API_PORT=9002
MINIO_UI_PORT=9003
AGENT_PORT=8100
AGENT_TARGET_PHONE=528123483030
AGENT_VALKEY_PORT=6380
AP_ENCRYPTION_KEY=dev-ap-encryption-key-16chars
AP_JWT_SECRET=dev-ap-jwt-secret-32-characters-long!!
COMPOSE_PROJECT_NAME=erp
ERP_APP_PORT=5010
FRONTEND_URL=http://localhost:5010
ENVEOF
    log "✅ .env creado"
else
    log "✅ .env ya existe"
fi

# ── 6. Pull imágenes ──
log "📦 Pull de imágenes Docker..."
docker pull pgvector/pgvector:pg15 &
docker pull postgrest/postgrest &
docker pull minio/minio:latest &
docker pull valkey/valkey:8-alpine &
docker pull rabbitmq:3-management-alpine &
docker pull nginx:stable-alpine &
wait
log "✅ Imágenes base descargadas"

# ── 7. Build ERP App ──
log "🏗️  Construyendo ERP App..."
docker compose build erp-app 2>&1 | tail -5
log "✅ Build completo"

# ── 8. Iniciar stack ──
log "🚀 Iniciando stack completo..."
docker compose up -d 2>&1 | tail -10

# ── 9. Verificar ──
echo ""
echo "=========================================="
echo "  Verificando servicios..."
echo "=========================================="
sleep 10
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | head -15

echo ""
echo "=========================================="
echo "  ✅ ERP-MAIN DESPLEGADO"
echo "=========================================="
echo "  ERP:     http://localhost:5010"
echo "  MinIO:   http://localhost:9002"
echo "  MinIO UI: http://localhost:9003"
echo "  PostgREST: http://localhost:3000"
echo ""
echo "  Logs: docker compose logs --tail 50"
echo "=========================================="
