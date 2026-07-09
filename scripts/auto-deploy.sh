#!/bin/sh
# ============================================================
# Nexus Auto-Deploy — Git pull + redeploy on changes
# Corre cada 2 minutos via cron en cada nodo.
# ============================================================
REPO_DIR="/opt/nexus-erp"
LOG_FILE="/var/log/nexus-autodeploy.log"

log() { echo "$(date -Iseconds) $*" >> "$LOG_FILE"; }

cd "$REPO_DIR" || exit 1

# Guardar hash actual
BEFORE=$(git rev-parse HEAD 2>/dev/null)

# Pull sin prompt
GIT_SSH_COMMAND="ssh -o StrictHostKeyChecking=no" git pull origin main 2>/dev/null || {
    log "Git pull failed (repo privado? sin SSH key?)"
    exit 1
}

AFTER=$(git rev-parse HEAD 2>/dev/null)

if [ "$BEFORE" != "$AFTER" ]; then
    log "New commits detected. Redeploying..."
    
    # Determinar si es primary o standby
    if pg_is_in_recovery -h localhost -t 2 > /dev/null 2>&1; then
        # Standby: solo lectura
        docker compose -f docker-compose.yml -f docker-compose.standby.yml up -d --remove-orphans 2>&1 | tail -3 >> "$LOG_FILE"
        log "Standby redeployed"
    else
        # Primary: full stack
        docker compose -f docker-compose.yml up -d --remove-orphans 2>&1 | tail -3 >> "$LOG_FILE"
        log "Primary redeployed"
    fi
else
    log "No changes"
fi
