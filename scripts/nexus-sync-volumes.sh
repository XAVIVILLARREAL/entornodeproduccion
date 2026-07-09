#!/bin/sh
# ============================================================
# NEXUS GRID — Volume Sync Engine v1.1
# Master sube volúmenes a pCloud, Replica los descarga.
# También intenta rsync directo via Tailscale.
# ============================================================

PCLOUD_URL="${PCLOUD_BRIDGE_URL:-http://pcloud-bridge:8090}"
PCLOUD_FOLDER="${PCLOUD_ROOT_FOLDER_ID:-29912860767}"
PCLOUD_TOKEN="${PCLOUD_BRIDGE_API_KEY:-}"
ROLE_FILE="${ROLE_FILE:-/shared/role}"
PEER_FILE="${PEER_FILE:-/shared/peer}"
LOG_FILE="${LOG_FILE:-/var/log/nexus-sync.log}"
SYNC_INTERVAL="${SYNC_INTERVAL:-300}"

log() { echo "$(date -Iseconds) [$HOSTNAME] $*" >> "$LOG_FILE"; }
log_stdout() { echo "$(date -Iseconds) [$HOSTNAME] $*"; }

is_master() {
    [ -f "$ROLE_FILE" ] && grep -qi "master" "$ROLE_FILE"
}

get_peer_ip() {
    cat "$PEER_FILE" 2>/dev/null || echo ""
}

# ── Sync directorio via pCloud ──
pcloud_upload() {
    local dir="$1"
    local name="$2"
    local tmp_file="/tmp/nexus-sync-${name}.tar.gz"
    local checksum_file="/tmp/nexus-sync-${name}.md5"

    [ ! -d "$dir" ] && { log "  $name: directory $dir not found"; return 1; }

    local old_sum=""
    [ -f "$checksum_file" ] && old_sum=$(cat "$checksum_file")
    local new_sum=$(find "$dir" -type f 2>/dev/null | wc -c 2>/dev/null)
    new_sum="$new_sum-$(stat -c %Y "$dir" 2>/dev/null || echo 0)"

    [ "$new_sum" = "$old_sum" ] && { log "  $name: no changes"; return 0; }

    log "  $name: uploading..."
    tar -czf "$tmp_file" -C "$(dirname "$dir")" "$(basename "$dir")" 2>/dev/null || { log "  $name: tar failed"; return 1; }

    curl -s -X POST \
        -F "file=@${tmp_file};filename=${name}.tar.gz" \
        -F "folder_id=$PCLOUD_FOLDER" \
        -H "X-API-Key: $PCLOUD_TOKEN" \
        "$PCLOUD_URL/api/storage/upload" > /dev/null 2>&1

    local rc=$?
    rm -f "$tmp_file"
    if [ $rc -eq 0 ]; then
        echo "$new_sum" > "$checksum_file"
        log "  $name: upload OK"
    else
        log "  $name: upload FAILED (rc=$rc)"
    fi
}

pcloud_download() {
    local dir="$1"
    local name="$2"
    local tmp_file="/tmp/nexus-sync-${name}.tar.gz"

    local file_id=""
    local list_output=$(curl -s "$PCLOUD_URL/api/storage/list?folder_id=$PCLOUD_FOLDER" -H "X-API-Key: $PCLOUD_TOKEN" 2>/dev/null)
    if [ -z "$list_output" ]; then
        log "  $name: pCloud list failed"
        return 1
    fi

    # Buscar file_id del archivo (formato JSON, probar variantes)
    file_id=$(echo "$list_output" | sed 's/.*"id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/' 2>/dev/null)
    if [ -z "$file_id" ] || [ "$file_id" = "$list_output" ]; then
        log "  $name: no remote file found"
        return 1
    fi

    local link_output=$(curl -s "$PCLOUD_URL/api/storage/link?file_id=$file_id" -H "X-API-Key: $PCLOUD_TOKEN" 2>/dev/null)
    local link=$(echo "$link_output" | sed 's/.*"link"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/' 2>/dev/null)

    if [ -z "$link" ] || [ "$link" = "$link_output" ]; then
        log "  $name: could not get download link"
        return 1
    fi

    log "  $name: downloading..."
    curl -s -o "$tmp_file" "$link" 2>/dev/null

    if [ -f "$tmp_file" ] && [ -s "$tmp_file" ]; then
        mkdir -p "$(dirname "$dir")"
        tar -xzf "$tmp_file" -C "$(dirname "$dir")" 2>/dev/null
        local rc=$?
        rm -f "$tmp_file"
        if [ $rc -eq 0 ]; then
            log "  $name: download + extract OK"
        else
            log "  $name: extract FAILED"
        fi
    else
        log "  $name: download file empty"
        rm -f "$tmp_file"
    fi
}

rsync_direct() {
    local dir="$1"
    local name="$2"
    local peer_ip="$3"
    local ssh_port="${4:-22}"

    [ -z "$peer_ip" ] && return 1
    [ ! -d "$dir" ] && return 1
    nc -z -w3 "$peer_ip" "$ssh_port" 2>/dev/null || return 1

    log "  $name: direct rsync to $peer_ip..."
    rsync -az --delete -e "ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10" \
        "$dir/" "root@${peer_ip}:${dir}/" 2>/dev/null && \
        log "  $name: rsync OK" || log "  $name: rsync FAILED"
}

# ═══════════════════════════════════════════════
# MAIN
# ═══════════════════════════════════════════════

while true; do
    log "=== Nexus Sync cycle ==="
    log_stdout "Nexus Sync: checking role..."

    if is_master; then
        log "Role: MASTER — uploading volumes"
        pcloud_upload "/data/minio" "minio-data"
        pcloud_upload "/evolution/instances" "evolution-instances"
        pcloud_upload "/evolution/store" "evolution-store"
        pcloud_upload "/backups" "erp-backups"

        PEER=$(get_peer_ip)
        if [ -n "$PEER" ]; then
            log "Direct rsync to peer $PEER"
            rsync_direct "/data/minio" "minio-data" "$PEER" &
            rsync_direct "/backups" "backups" "$PEER" &
        fi
    else
        log "Role: REPLICA — downloading volumes"
        pcloud_download "/data/minio" "minio-data"
        pcloud_download "/evolution/instances" "evolution-instances"
        pcloud_download "/evolution/store" "evolution-store"
        pcloud_download "/backups" "erp-backups"
    fi

    log "=== Sync cycle complete ==="
    sleep "$SYNC_INTERVAL"
done
