#!/bin/sh
# Nexus ERP - Script de Respaldo Automático (15 días rotativos)

BACKUP_DIR="/backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS=15

echo "[$(date)] 🚀 Iniciando ciclo de respaldo..."

# 1. Respaldo de Base de Datos
echo "[$(date)] 📦 Respaldando PostgreSQL..."
pg_dump -h postgres-db -U postgres -d postgres -F c -f "$BACKUP_DIR/db_$TIMESTAMP.dump"
if [ $? -eq 0 ]; then
    echo "✅ Base de datos respaldada."
else
    echo "❌ Error al respaldar base de datos."
fi

# 2. Respaldo de Archivos (MinIO)
echo "[$(date)] 📂 Respaldando archivos de MinIO..."
mkdir -p "$BACKUP_DIR/files_$TIMESTAMP"
mc alias set local http://minio:9000 admin Produccion1520-
mc mirror --quiet local "$BACKUP_DIR/files_$TIMESTAMP"
if [ $? -eq 0 ]; then
    echo "✅ Archivos respaldados."
    # Comprimimos la carpeta de archivos para ahorrar espacio
    tar -czf "$BACKUP_DIR/files_$TIMESTAMP.tar.gz" -C "$BACKUP_DIR" "files_$TIMESTAMP"
    rm -rf "$BACKUP_DIR/files_$TIMESTAMP"
else
    echo "❌ Error al respaldar archivos."
fi

# 3. Limpieza de archivos viejos (Rotación de 15 días)
echo "[$(date)] 🧹 Limpiando respaldos antiguos (Mayores a $RETENTION_DAYS días)..."
find "$BACKUP_DIR" -type f -mtime +$RETENTION_DAYS -name "*.dump" -delete
find "$BACKUP_DIR" -type f -mtime +$RETENTION_DAYS -name "*.tar.gz" -delete

echo "[$(date)] ✨ Ciclo de respaldo completado."
