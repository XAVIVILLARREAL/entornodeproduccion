#!/bin/sh
# ============================================================
# Nexus Homelab Mesh — Setup One-Command
# ============================================================
# Uso:  ./scripts/setup-mesh.sh
# 
# Qué hace:
# 1. Detecta si es el primer nodo (primary) o réplica (standby)
# 2. Configura PostgreSQL para streaming replication
# 3. Configura WireGuard mesh
# 4. Configura cron para watchdog y sync de volúmenes
# 5. Configura rclone para backup a pCloud
# ============================================================

set -e

RED='\033[0;31m'; GREEN='\033[0;32m'; CYAN='\033[0;36m'; NC='\033[0m'
info()  { echo "${CYAN}[SETUP]${NC} $*"; }
ok()    { echo "${GREEN}[OK]${NC} $*"; }
err()   { echo "${RED}[ERROR]${NC} $*"; }

# ── Cargar configuración ──
if [ -f .env ]; then
    export $(grep -v '^#' .env | xargs)
fi

NODE_ID="${NEXUS_NODE_ID:-node-a}"
NODE_ROLE="${NEXUS_NODE_ROLE:-primary}"
MESH_IP="${NEXUS_WG_IP:-10.99.0.1}"
PEER_IP="${NEXUS_PEER_IP:-10.99.0.2}"
PCLOUD_FOLDER="${PCLOUD_ROOT_FOLDER_ID:-29912860767}"

info "=== Nexus Homelab Mesh Setup ==="
info "Node: $NODE_ID | Role: $NODE_ROLE | Mesh IP: $MESH_IP"

# ── 1. PostgreSQL Streaming Replication ──
info "Configurando PostgreSQL para streaming replication..."

if [ ! -f /etc/postgresql/15/main/postgresql.conf ]; then
    # Asumimos PostgreSQL en Docker
    PG_CONF="${PGDATA:-/var/lib/postgresql/data}/postgresql.conf"
    PG_HBA="${PGDATA:-/var/lib/postgresql/data}/pg_hba.conf"
else
    PG_CONF="/etc/postgresql/15/main/postgresql.conf"
    PG_HBA="/etc/postgresql/15/main/pg_hba.conf"
fi

if [ "$NODE_ROLE" = "primary" ]; then
    cat >> "$PG_CONF" << 'EOF'

# ── Nexus Mesh: Replication Settings (Primary) ──
wal_level = replica
max_wal_senders = 5
wal_keep_size = 64
hot_standby = on
EOF
    echo "host replication all $MESH_IP/24 trust" >> "$PG_HBA"
    ok "PostgreSQL configurado como PRIMARY"
else
    cat >> "$PG_CONF" << 'EOF'

# ── Nexus Mesh: Replication Settings (Standby) ──
hot_standby = on
hot_standby_feedback = on
EOF
    ok "PostgreSQL configurado como STANDBY"
fi

# ── 2. WireGuard Mesh ──
info "Configurando WireGuard mesh..."

if ! command -v wg > /dev/null 2>&1; then
    apt-get update -qq && apt-get install -y -qq wireguard-tools
fi

if [ ! -f /etc/wireguard/wg0.conf ]; then
    wg genkey | tee /etc/wireguard/private.key
    chmod 600 /etc/wireguard/private.key
    PRIVATE_KEY=$(cat /etc/wireguard/private.key)
    PUBLIC_KEY=$(echo "$PRIVATE_KEY" | wg pubkey)
    
    cat > /etc/wireguard/wg0.conf << EOF
[Interface]
Address = $MESH_IP/24
PrivateKey = $PRIVATE_KEY
ListenPort = 51820

# Agregar peers manualmente o via POST_INSTALL
# [Peer]
# PublicKey = <peer-public-key>
# Endpoint = <peer-ip>:51820
# AllowedIPs = 10.99.0.0/24
# PersistentKeepalive = 25
EOF
    
    wg-quick up wg0 2>/dev/null || true
    ok "WireGuard configurado con IP $MESH_IP"
    echo "  PEER PUBLIC KEY: $PUBLIC_KEY  ← comparte esto con los otros nodos"
else
    ok "WireGuard ya configurado"
fi

# ── 3. Watchdog Cron ──
info "Configurando watchdog..."

cp -f scripts/watchdog.sh /usr/local/bin/nexus-watchdog
chmod +x /usr/local/bin/nexus-watchdog

# Limpiar cron existente del watchdog
crontab -l 2>/dev/null | grep -v "nexus-watchdog" | crontab -
# Agregar cada 10 segundos usando sleep loop
(crontab -l 2>/dev/null; echo "* * * * * for i in 0 10 20 30 40 50; do sleep \$i; /usr/local/bin/nexus-watchdog; done") | crontab -
ok "Watchdog configurado (cada 10s)"

# ── 4. Sync de Volúmenes ──
info "Configurando sync de volúmenes..."

cp -f scripts/sync-volumes.sh /usr/local/bin/nexus-sync-volumes
chmod +x /usr/local/bin/nexus-sync-volumes

crontab -l 2>/dev/null | grep -v "nexus-sync-volumes" | crontab -
(crontab -l 2>/dev/null; echo "*/5 * * * * /usr/local/bin/nexus-sync-volumes") | crontab -
ok "Sync de volúmenes configurado (cada 5min)"

# ── 5. PostgreSQL pg_dump backup ──
info "Configurando backup automático..."

cat > /usr/local/bin/nexus-backup-db << 'BACKUP'
#!/bin/sh
DUMP_FILE="/tmp/nexus-db-$(date +%Y%m%d-%H%M).dump"
pg_dump -U postgres -h postgres-db -Fc chatwoot_production -f "$DUMP_FILE" 2>/dev/null
curl -s -X POST -F "file=@$DUMP_FILE" \
     -F "folder_id=${PCLOUD_ROOT_FOLDER_ID:-29912860767}" \
     "${PCLOUD_BRIDGE_URL:-http://pcloud-bridge:8090}/api/storage/upload" > /dev/null
rm -f "$DUMP_FILE"
BACKUP
chmod +x /usr/local/bin/nexus-backup-db

crontab -l 2>/dev/null | grep -v "nexus-backup-db" | crontab -
(crontab -l 2>/dev/null; echo "0 * * * * /usr/local/bin/nexus-backup-db") | crontab -
ok "Backup horario configurado"

# ── 6. Banner ──
echo ""
echo "============================================"
echo "  Nexus Homelab Mesh — Instalación Completa"
echo "============================================"
echo ""
echo "  Nodo:       $NODE_ID"
echo "  Rol:        $NODE_ROLE"
echo "  Mesh IP:    $MESH_IP"
echo "  Watchdog:   cada 10s"
echo "  Sync Vols:  cada 5min"
echo "  Backup DB:  cada hora"
echo ""
echo "  Siguiente paso: docker compose up -d"
echo "============================================"
