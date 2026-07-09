#!/bin/sh
MASTER="100.106.163.9"
SSH_KEY="/root/.ssh/id_nexus"
SSH_CMD="ssh -o StrictHostKeyChecking=no -i $SSH_KEY"
LOG="/var/log/nexus-volume-sync.log"
VOLUMES="/var/lib/docker/volumes"

log() { echo "$(date -Iseconds) $*" >> "$LOG"; }

log "=== Starting volume sync ==="

rsync -az --delete -e "$SSH_CMD" \
  "$MASTER:$VOLUMES/compose-compress-primary-pixel-j3w4i4_erp-minio-data/_data/" \
  "$VOLUMES/erp_erp-minio-data/_data/" 2>> "$LOG" && log "minio OK" || log "minio FAIL"

rsync -az --delete -e "$SSH_CMD" \
  "$MASTER:$VOLUMES/compose-compress-primary-pixel-j3w4i4_evolution-instances/_data/" \
  "$VOLUMES/erp_evolution-instances/_data/" 2>> "$LOG" && log "evolution-instances OK" || log "evolution-instances FAIL"

rsync -az --delete -e "$SSH_CMD" \
  "$MASTER:$VOLUMES/compose-compress-primary-pixel-j3w4i4_evolution-store/_data/" \
  "$VOLUMES/erp_evolution-store/_data/" 2>> "$LOG" && log "evolution-store OK" || log "evolution-store FAIL"

log "=== Volume sync complete ==="
