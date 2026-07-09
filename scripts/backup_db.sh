#!/bin/bash
# =====================================================
# Script de Backup para Supabase PostgreSQL
# Ejecución: docker exec supabase-full-db-motor bash /scripts/backup_db.sh
# =====================================================

set -e

# Configuración
BACKUP_DIR="/tmp/backups"
DATE=$(date +%Y%m%d_%H%M%S)
DB_NAME="postgres"
DB_USER="postgres"
RETENTION_DAYS=7

# Crear directorio de backups
mkdir -p ${BACKUP_DIR}

# Log
echo "[$(date)] Iniciando backup..."

# Ejecutar pg_dump
pg_dump -U ${DB_USER} ${DB_NAME} \
  --no-owner \
  --no-acl \
  --disable-triggers \
  -f ${BACKUP_DIR}/backup_${DATE}.sql

# Verificar tamaño
SIZE=$(du -h ${BACKUP_DIR}/backup_${DATE}.sql | cut -f1)
echo "[$(date)] Backup completado: backup_${DATE}.sql (${SIZE})"

# Limpiar backups antiguos
find ${BACKUP_DIR} -name "backup_*.sql" -mtime +${RETENTION_DAYS} -delete
echo "[$(date)] Limpieza de backups antiguos completada"

# Listar backups actuales
echo "=== Backups actuales ==="
ls -lh ${BACKUP_DIR}/

echo "[$(date)] Proceso terminado exitosamente"
