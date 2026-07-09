#!/bin/sh
# ============================================================
# NEXUS GRID — Init / Failover
# Configura PostgreSQL (master/replica) según el rol detectado
# y maneja failover automático si el master muere.
# ============================================================

NODE_ROLE="${NEXUS_ROLE:-auto}"
PEER_IP="${NEXUS_PEER:-}"
PGDATA="${PGDATA:-/var/lib/postgresql/data}"
PG_REPLICA_USER="${PG_REPLICA_USER:-replicator}"
PG_REPLICA_PASSWORD="${PG_REPLICA_PASSWORD:-replica123}"
PRIMARY_HOST="${PRIMARY_HOST:-}"
SHARED_DIR="/shared"

log() { echo "$(date -Iseconds) [NEXUS-INIT] $*"; }

wait_for_role_file() {
    while [ ! -f "${SHARED_DIR}/role" ]; do
        log "Waiting for nexus-discovery to determine role..."
        sleep 2
    done
    ROLE=$(cat "${SHARED_DIR}/role" 2>/dev/null)
    PEER=$(cat "${SHARED_DIR}/peer" 2>/dev/null)
    log "Role detected: $ROLE (peer: $PEER)"
}

setup_pg_master() {
    log "Configuring PostgreSQL as MASTER..."

    local_conf="${PGDATA}/postgresql.conf"
    pg_hba="${PGDATA}/pg_hba.conf"

    if [ -f "$local_conf" ]; then
        # Enable replication settings
        grep -q "^wal_level" "$local_conf" && \
            sed -i "s/^wal_level.*/wal_level = replica/" "$local_conf" || \
            echo "wal_level = replica" >> "$local_conf"

        grep -q "^max_wal_senders" "$local_conf" && \
            sed -i "s/^max_wal_senders.*/max_wal_senders = 5/" "$local_conf" || \
            echo "max_wal_senders = 5" >> "$local_conf"

        grep -q "^max_replication_slots" "$local_conf" && \
            sed -i "s/^max_replication_slots.*/max_replication_slots = 5/" "$local_conf" || \
            echo "max_replication_slots = 5" >> "$local_conf"

        grep -q "^hot_standby" "$local_conf" && \
            sed -i "s/^hot_standby.*/hot_standby = on/" "$local_conf" || \
            echo "hot_standby = on" >> "$local_conf"

        grep -q "^listen_addresses" "$local_conf" && \
            sed -i "s/^listen_addresses.*/listen_addresses = '*'/" "$local_conf" || \
            echo "listen_addresses = '*'" >> "$local_conf"
    fi

    if [ -f "$pg_hba" ]; then
        grep -q "replicator" "$pg_hba" || \
            echo "host replication $PG_REPLICA_USER samenet md5" >> "$pg_hba"
    fi

    log "Master config complete"
}

setup_pg_replica() {
    log "Configuring PostgreSQL as REPLICA..."

    PRIMARY="${PRIMARY_HOST:-$PEER_IP}"

    if [ -z "$PRIMARY" ]; then
        log "ERROR: No primary host specified"
        return 1
    fi

    # If data dir is empty, clone from primary
    if [ ! -f "${PGDATA}/PG_VERSION" ]; then
        log "Cloning from primary: $PRIMARY"
        pg_basebackup -h "$PRIMARY" -D "$PGDATA" -U "$PG_REPLICA_USER" -v -P --wal-method=stream
        touch "${PGDATA}/standby.signal"

        log "Configuring recovery..."
        cat >> "${PGDATA}/postgresql.conf" << EOF
primary_conninfo = 'host=$PRIMARY port=5432 user=$PG_REPLICA_USER password=$PG_REPLICA_PASSWORD application_name=nexus_replica'
primary_slot_name = 'replica_$(hostname)'
hot_standby = on
EOF
    else
        # Already has data, ensure standby mode
        touch "${PGDATA}/standby.signal"
    fi

    log "Replica config complete"
}

handle_failover() {
    log "=== FAILOVER DETECTED ==="
    log "Promoting self to MASTER"

    # Remove standby signal
    rm -f "${PGDATA}/standby.signal"

    # Promote
    pg_ctl promote -D "$PGDATA" 2>/dev/null || true

    # Ensure master config
    setup_pg_master

    log "Failover complete — this node is now MASTER"
}

# ═══════════════════════════════════════════════
# MAIN
# ═══════════════════════════════════════════════

log "Nexus Init starting..."

wait_for_role_file

if echo "$ROLE" | grep -qi "master"; then
    # Check if we were a replica before (failover scenario)
    if [ -f "${PGDATA}/standby.signal" ]; then
        handle_failover
    else
        setup_pg_master
    fi
else
    setup_pg_replica
fi

log "Nexus Init complete"
exit 0
