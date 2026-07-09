#!/bin/sh
# ============================================================
# NEXUS GRID — Watchdog Sidecar
# Monitorea /shared/ts_authkey y conecta Tailscale automáticamente.
# También verifica salud del peer y gatilla failover si es necesario.
# ============================================================

SHARED_DIR="/shared"
AUTHKEY_FILE="${SHARED_DIR}/ts_authkey"
ROLE_FILE="${SHARED_DIR}/role"
PEER_FILE="${SHARED_DIR}/peer"
FAILOVER_FILE="${SHARED_DIR}/failover_trigger"
LAST_KEY=""

log() { echo "$(date -Iseconds) [WATCHDOG] $*"; }

# ── Conectar Tailscale ──
connect_tailscale() {
    local key="$1"
    log "Connecting Tailscale with auth key..."
    tailscale up --authkey "$key" --accept-routes --accept-dns=true --advertise-tags=tag:nexus
    local rc=$?
    if [ $rc -eq 0 ]; then
        local ip=$(tailscale ip -4 2>/dev/null)
        log "Connected! IP: $ip"
    else
        log "Tailscale connection failed (rc=$rc)"
    fi
    return $rc
}

# ── Health check del peer ──
check_peer_health() {
    local peer
    peer=$(cat "$PEER_FILE" 2>/dev/null)
    [ -z "$peer" ] && return 0

    if ping -c 1 -W 3 "$peer" >/dev/null 2>&1; then
        return 0
    fi

    log "Peer $peer not reachable!"
    return 1
}

# ═══════════════════════════════════════════════
log "Nexus Watchdog starting..."

while true; do
    # 1. Check for new Tailscale auth key
    if [ -f "$AUTHKEY_FILE" ]; then
        NEW_KEY=$(cat "$AUTHKEY_FILE" 2>/dev/null)
        if [ -n "$NEW_KEY" ] && [ "$NEW_KEY" != "$LAST_KEY" ]; then
            log "New auth key detected"
            if connect_tailscale "$NEW_KEY"; then
                LAST_KEY="$NEW_KEY"
                rm -f "$AUTHKEY_FILE"
            fi
        fi
    fi

    # 2. Check if Tailscale is connected
    TS_IP=$(tailscale ip -4 2>/dev/null)
    if [ -n "$TS_IP" ]; then
        log "Tailscale OK: $TS_IP"
    fi

    # 3. Check failover trigger
    if [ -f "$FAILOVER_FILE" ]; then
        log "Failover triggered via API"
        echo "master" > "$ROLE_FILE"
        rm -f "$FAILOVER_FILE"
    fi

    sleep 10
done
