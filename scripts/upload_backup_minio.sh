#!/bin/bash
# Script para subir backup a MinIO
# Autor: Juan AI Agent
# Uso: docker exec supabase-full-db-motor bash /scripts/upload_backup_minio.sh

set -e

echo "[$(date)] Iniciando upload de backup a MinIO..."

# Configuración
MINIO_ALIAS="erp"
MINIO_BUCKET="backups-db"
BACKUP_FILE="/tmp/backup_db.sql"
DATE_TAG=$(date +%Y%m%d_%H%M%S)

# Crear backup
echo "[$(date)] Creando backup..."
pg_dump -U postgres postgres --no-owner --no-acl --disable-triggers -f ${BACKUP_FILE}

# Verificar que el backup existe
if [ ! -f ${BACKUP_FILE} ]; then
    echo "[$(date)] ERROR: Backup no encontrado"
    exit 1
fi

# Obtener tamaño
SIZE=$(du -h ${BACKUP_FILE} | cut -f1)
echo "[$(date)] Backup creado: ${SIZE}"

# Verificar conexión a MinIO
echo "[$(date)] Verificando conexión a MinIO..."
mc alias list | grep ${MINIO_ALIAS} || mc alias set ${MINIO_ALIAS} http://minio_storage:9000 admin Produccion1520-

# Crear bucket si no existe
echo "[$(date)] Verificando bucket..."
mc mb ${MINIO_ALIAS}/${MINIO_BUCKET} --ignore-existing 2>/dev/null || true

# Subir archivo
echo "[$(date)] Subiendo a MinIO..."
mc cp ${BACKUP_FILE} ${MINIO_ALIAS}/${MINIO_BUCKET}/backup_${DATE_TAG}.sql

echo "[$(date)] Upload completado exitosamente!"
echo "[$(date)] Verificando archivo..."
mc ls ${MINIO_ALIAS}/${MINIO_BUCKET}/

echo "[$(date)] Proceso terminado"
