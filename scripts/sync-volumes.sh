#!/bin/sh
# ============================================================
# Nexus Homelab Mesh — Sync de Volúmenes vía pCloud
# Corre cada 5 minutos via cron.
# Solo sincroniza si este nodo NO es primario
# (el primario sube, los standbys descargan).
# ============================================================

PCLOUD_URL="${PCLOUD_BRIDGE_URL:-http://pcloud-bridge:8090}"
PCLOUD_FOLDER="${PCLOUD_ROOT_FOLDER_ID:-29912860767}"
MINIO_DATA="${MINIO_DATA_DIR:-/data/minio}"
EVOLUTION_DATA="${EVOLUTION_DATA_DIR:-/data/evolution}"
LOG_FILE="/var/log/nexus-sync.log"

log() { echo "$(date -Iseconds) [$HOSTNAME] $*" >> "$LOG_FILE"; }

# ── ¿Soy primario? ──
am_primary() {
    pg_is_in_recovery -h localhost -t 2 > /dev/null 2>&1
    return $?
}

# ── Sincronizar una carpeta ──
sync_upload() {
    local_dir="$1"
    remote_name="$2"
    [ ! -d "$local_dir" ] && return
    tar -czf "/tmp/${remote_name}.tar.gz" -C "$(dirname "$local_dir")" "$(basename "$local_dir")" 2>/dev/null
    curl -s -X POST -F "file=@/tmp/${remote_name}.tar.gz" \
         -F "folder_id=$PCLOUD_FOLDER" \
         "$PCLOUD_URL/api/storage/upload" > /dev/null 2>&1
    rm -f "/tmp/${remote_name}.tar.gz"
    log "Uploaded $remote_name"
}

sync_download() {
    local_dir="$1"
    remote_name="$2"
    # Buscar archivo en pCloud
    FILE_ID=$(curl -s "$PCLOUD_URL/api/storage/list?folder_id=$PCLOUD_FOLDER" \
        | python3 -c "import json,sys; [print(f['id']) for f in json.load(sys.stdin) if f.get('name')=='${remote_name}.tar.gz']" 2>/dev/null)
    
    if [ -n "$FILE_ID" ]; then
        LINK=$(curl -s "$PCLOUD_URL/api/storage/link?file_id=$FILE_ID" \
            | python3 -c "import json,sys; print(json.load(sys.stdin).get('link',''))" 2>/dev/null)
        if [ -n "$LINK" ]; then
            curl -s -o "/tmp/${remote_name}.tar.gz" "$LINK" 2>/dev/null
            tar -xzf "/tmp/${remote_name}.tar.gz" -C "$(dirname "$local_dir")" 2>/dev/null
            rm -f "/tmp/${remote_name}.tar.gz"
            log "Downloaded $remote_name"
        fi
    fi
}

# ═══════════════════════════════════════════════
if am_primary; then
    log "Primary: uploading volumes to pCloud"
    sync_upload "$MINIO_DATA" "minio-data"
    sync_upload "$EVOLUTION_DATA" "evolution-data"
else
    log "Standby: downloading volumes from pCloud"
    sync_download "$MINIO_DATA" "minio-data"
    sync_download "$EVOLUTION_DATA" "evolution-data"
fi
