#!/bin/sh
# ============================================================
# NEXUS GRID - Auto-Failover Watchdog
# Monitorea el master PostgreSQL. Si falla, promueve la replica.
# ============================================================

MASTER_HOST="100.106.163.9"
MASTER_PORT="15432"
CHECK_INTERVAL=30
MAX_FAILS=3
FAIL_FILE="/tmp/nexus-master-failures"
ROLE_FILE="/shared/role"
PGDATA="/var/lib/postgresql/data"
LOG="/var/log/nexus-failover.log"

log() { echo "$(date -Iseconds) [WATCHDOG] $*" >> "$LOG"; }

# Leer contador de fallos actual
if [ -f "$FAIL_FILE" ]; then
    FAILS=$(cat "$FAIL_FILE")
else
    FAILS=0
fi

# Verificar si ya soy master
CURRENT_ROLE="replica"
if docker exec erp-postgres-db-1 psql -U postgres -h localhost -t -c "SELECT pg_is_in_recovery()" 2>/dev/null | grep -q "f"; then
    CURRENT_ROLE="master"
fi

# Probar conexion al master
if nc -zw3 "$MASTER_HOST" "$MASTER_PORT" 2>/dev/null; then
    # Master responde - resetear contador
    FAILS=0
    echo "$FAILS" > "$FAIL_FILE"
else
    # Master no responde - incrementar contador
    FAILS=$((FAILS + 1))
    echo "$FAILS" > "$FAIL_FILE"
    log "Master not reachable (failure $FAILS/$MAX_FAILS)"
fi

# Si superamos el maximo de fallos y aun soy replica, promover
if [ "$FAILS" -ge "$MAX_FAILS" ] && [ "$CURRENT_ROLE" = "replica" ]; then
    log "=========================================="
    log "MASTER FAILOVER DETECTED - Promoting self"
    log "Master $MASTER_HOST:$MASTER_PORT unreachable for $FAILS checks"
    
    # Promover PostgreSQL a master
    docker exec erp-postgres-db-1 sh -c "pg_ctl promote -D $PGDATA" 2>> "$LOG"
    PROMOTE_RESULT=$?
    
    if [ $PROMOTE_RESULT -eq 0 ]; then
        log "PostgreSQL promoted to master successfully"
        echo "master" > "$ROLE_FILE" 2>/dev/null
        log "Role file updated to master"
        log "FAILOVER COMPLETE - This node is now MASTER"
    else
        log "FAILOVER FAILED - pg_ctl promote returned $PROMOTE_RESULT"
    fi
    
    # Resetear contador
    FAILS=0
    echo "$FAILS" > "$FAIL_FILE"
fi

exit 0
