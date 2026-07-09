#!/bin/sh
# ============================================================
# NEXUS GRID — Volume Migration Tool
# Migra volúmenes viejos (nombres hardcodeados de Dokploy)
# a los nuevos nombres portátiles del Nexus Grid.
#
# Uso: sh scripts/nexus-volume-migrate.sh
# ============================================================

OLD_PREFIX="compose-compress-primary-pixel-j3w4i4"

log() { echo "$(date -Iseconds) [$HOSTNAME] $*"; }

# Mapeo: volumen_viejo -> volumen_nuevo
declare -A VOLUME_MAP
VOLUME_MAP["${OLD_PREFIX}_erp-db-data"]="nexus-erp-db-data"
VOLUME_MAP["${OLD_PREFIX}_erp-minio-data"]="nexus-erp-minio-data"
VOLUME_MAP["${OLD_PREFIX}_chatwoot-redis-data"]="nexus-chatwoot-redis-data"
VOLUME_MAP["${OLD_PREFIX}_evolution-instances"]="nexus-evolution-instances"
VOLUME_MAP["${OLD_PREFIX}_evolution-store"]="nexus-evolution-store"
VOLUME_MAP["${OLD_PREFIX}_evolution-redis-data"]="nexus-evolution-redis-data"
VOLUME_MAP["${OLD_PREFIX}_evolution-rabbitmq-data"]="nexus-evolution-rabbitmq-data"
VOLUME_MAP["${OLD_PREFIX}_agent-valkey-data"]="nexus-agent-valkey-data"
VOLUME_MAP["${OLD_PREFIX}_activepieces-cache"]="nexus-activepieces-cache"
VOLUME_MAP["${OLD_PREFIX}_activepieces-redis-data"]="nexus-activepieces-redis-data"

migrate_volume() {
    local old_name="$1"
    local new_name="$2"
    local tmp_dir="/tmp/nexus-migrate-$(basename $new_name)"

    log "Checking: $old_name -> $new_name"

    # Does old volume exist?
    if ! docker volume inspect "$old_name" >/dev/null 2>&1; then
        log "  Old volume $old_name not found, skipping"
        return
    fi

    # Does new volume already exist?
    if docker volume inspect "$new_name" >/dev/null 2>&1; then
        log "  New volume $new_name already exists, checking if migration needed"
        local old_size=$(docker run --rm -v "${old_name}:/data" alpine du -sh /data 2>/dev/null | awk '{print $1}')
        local new_size=$(docker run --rm -v "${new_name}:/data" alpine du -sh /data 2>/dev/null | awk '{print $1}')
        log "  Old: $old_size | New: $new_size"
        if [ "$old_size" != "$new_size" ]; then
            log "  WARNING: Sizes differ but new volume exists. Skipping."
        fi
        return
    fi

    log "  Migrating $old_name to $new_name..."

    # Create new volume
    docker volume create "$new_name" >/dev/null

    # Copy data
    rm -rf "$tmp_dir" 2>/dev/null
    mkdir -p "$tmp_dir"

    docker run --rm -v "${old_name}:/from:ro" -v "${tmp_dir}:/to" alpine sh -c "cp -a /from/. /to/" 2>/dev/null
    docker run --rm -v "${tmp_dir}:/from:ro" -v "${new_name}:/to" alpine sh -c "cp -a /from/. /to/" 2>/dev/null

    rm -rf "$tmp_dir"

    log "  Migration complete: $old_name -> $new_name"
    log "  Run to clean up old: docker volume rm $old_name"
}

# ═══════════════════════════════════════════════
log "=== Nexus Volume Migration ==="
log "Old prefix: $OLD_PREFIX"

for old_name in "${!VOLUME_MAP[@]}"; do
    migrate_volume "$old_name" "${VOLUME_MAP[$old_name]}"
done

log "=== Migration complete ==="
log ""
log "Next steps:"
log "  1. Update docker-compose.yml to use new volume names"
log "  2. docker compose down && docker compose up -d"
log "  3. Verify data integrity"
log "  4. docker volume rm ${OLD_PREFIX}_*  (remove old volumes)"
