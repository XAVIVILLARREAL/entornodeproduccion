#!/bin/sh
# ============================================================
# NEXUS GRID DISCOVERY ENGINE v1.1
# Auto-detecta clones y determina rol usando Tailscale.
# ============================================================

NEXUS_ROLE="${NEXUS_ROLE:-auto}"
NEXUS_PEER_TAILSCALE="${NEXUS_PEER_TAILSCALE:-}"
NEXUS_PEER_DNS="${NEXUS_PEER_DNS:-}"
NEXUS_PROBE_PORT="${NEXUS_PROBE_PORT:-80}"
NEXUS_NODE_ID="${NEXUS_NODE_ID:-1}"
NEXUS_DOMAIN="${NEXUS_DOMAIN:-erp.xtremediagnostics.com}"
NEXUS_CHECK_INTERVAL="${NEXUS_CHECK_INTERVAL:-30}"
NEXUS_TAILSCALE_DISCOVERY="${NEXUS_TAILSCALE_DISCOVERY:-false}"
SHARED_DIR="/shared"

mkdir -p "$SHARED_DIR"
ROLE_FILE="${SHARED_DIR}/role"
PEER_FILE="${SHARED_DIR}/peer"
HEALTH_FILE="${SHARED_DIR}/health"

log() { echo "$(date -Iseconds) [NEXUS] $*"; }

# ── Obtener IP Tailscale ──
get_ts_ip() {
    tailscale ip -4 2>/dev/null || echo ""
}

# ── Descubrir peer ──
discover_peer() {
    if [ -n "$NEXUS_PEER_TAILSCALE" ]; then
        echo "$NEXUS_PEER_TAILSCALE"
        return 0
    fi

    if [ -n "$NEXUS_PEER_DNS" ]; then
        RESOLVED=$(getent hosts "$NEXUS_PEER_DNS" 2>/dev/null | head -1 | awk '{print $1}')
        if [ -n "$RESOLVED" ] && [ "$RESOLVED" != "127.0.0.1" ]; then
            echo "$RESOLVED"
            return 0
        fi
    fi

    if [ "$NEXUS_TAILSCALE_DISCOVERY" = "true" ]; then
        MY_IP=$(get_ts_ip)
        if [ -n "$MY_IP" ]; then
            for IP in $(tailscale status 2>/dev/null | grep -v "$MY_IP" | awk '{print $1}'); do
                if [ -n "$IP" ] && [ "$IP" != "100.100.100.100" ]; then
                    log "Discovered peer via Tailscale: $IP"
                    echo "$IP"
                    return 0
                fi
            done
        fi
    fi

    PUBLIC_IP=$(getent hosts "$NEXUS_DOMAIN" 2>/dev/null | awk '{print $1}' | head -1)
    if [ -n "$PUBLIC_IP" ]; then
        MY_PUBLIC=$(curl -s --connect-timeout 5 https://api.ipify.org 2>/dev/null || curl -s --connect-timeout 5 https://ifconfig.me 2>/dev/null)
        if [ -n "$MY_PUBLIC" ] && [ "$PUBLIC_IP" != "$MY_PUBLIC" ]; then
            log "Discovered peer via public DNS: $PUBLIC_IP"
            echo "$PUBLIC_IP"
            return 0
        fi
    fi

    return 1
}

# ── Probar peer ──
probe_peer() {
    PEER_IP="$1"
    [ -z "$PEER_IP" ] && return 1

    if [ "$NEXUS_TAILSCALE_DISCOVERY" = "true" ]; then
        if tailscale ping --c 1 --timeout 5s "$PEER_IP" 2>/dev/null | grep -q "pong"; then
            return 0
        fi
    fi

    if nc -z -w5 "$PEER_IP" "$NEXUS_PROBE_PORT" 2>/dev/null; then
        return 0
    fi

    return 1
}

# ── Determinar rol ──
determine_role() {
    if [ "$NEXUS_ROLE" = "master" ] || [ "$NEXUS_ROLE" = "replica" ]; then
        echo "$NEXUS_ROLE"
        return
    fi

    PEER_IP=$(cat "$PEER_FILE" 2>/dev/null)

    if [ -z "$PEER_IP" ] || ! probe_peer "$PEER_IP"; then
        echo "master"
        return
    fi

    MY_TS=$(get_ts_ip)
    if [ -n "$MY_TS" ] && command -v awk >/dev/null 2>&1; then
        PEER_TS="$PEER_IP"
        LOWER=$(printf '%s\n%s\n' "$MY_TS" "$PEER_TS" | sort -V | head -1)
        if [ "$LOWER" = "$MY_TS" ]; then
            echo "master"
        else
            echo "replica"
        fi
        return
    fi

    if [ "$NEXUS_NODE_ID" = "1" ]; then
        echo "master"
    else
        echo "replica"
    fi
}

# ── Escribir estado ──
write_state() {
    ROLE="$1"
    PEER_IP="$2"
    echo "$ROLE" > "$ROLE_FILE"
    echo "${PEER_IP:-}" > "$PEER_FILE"
    echo "{\"node_id\":\"$NEXUS_NODE_ID\",\"role\":\"$ROLE\",\"peer\":\"${PEER_IP:-null}\",\"timestamp\":\"$(date -Iseconds)\"}" > "$HEALTH_FILE"

    cat > "${SHARED_DIR}/nexus.env" << EOF
NEXUS_ROLE=$ROLE
NEXUS_PEER=$PEER_IP
NEXUS_NODE_ID=$NEXUS_NODE_ID
EOF
}

# ═══════════════════════════════════════════════
log "Nexus Grid Discovery Engine v1.1"
log "Node ID: $NEXUS_NODE_ID | Mode: $NEXUS_ROLE"

while true; do
    PEER_FOUND=""
    if [ "$NEXUS_ROLE" != "master" ]; then
        PEER_FOUND=$(discover_peer)
    fi

    if [ -n "$PEER_FOUND" ]; then
        if probe_peer "$PEER_FOUND"; then
            echo "$PEER_FOUND" > "$PEER_FILE"
            log "Peer alive: $PEER_FOUND"
        else
            log "Peer $PEER_FOUND not responding"
            rm -f "$PEER_FILE"
            PEER_FOUND=""
        fi
    else
        CURRENT_PEER=$(cat "$PEER_FILE" 2>/dev/null)
        if [ -n "$CURRENT_PEER" ] && ! probe_peer "$CURRENT_PEER"; then
            log "Lost peer: $CURRENT_PEER"
            rm -f "$PEER_FILE"
        fi
    fi

    ROLE=$(determine_role)
    write_state "$ROLE" "$(cat "$PEER_FILE" 2>/dev/null)"
    log "Role: $ROLE | Peer: $(cat "$PEER_FILE" 2>/dev/null || echo 'none')"

    sleep "$NEXUS_CHECK_INTERVAL"
done
