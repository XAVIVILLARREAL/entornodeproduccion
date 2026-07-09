#!/bin/bash
# =====================================================
# Script de Programación de Backup Automático
# Añadir a crontab del contenedor
# =====================================================

# Configurar crontab para ejecutar backup diariamente a las 3am
CRON_JOB="0 3 * * * /scripts/backup_db.sh >> /tmp/backup.log 2>&1"

# Verificar si ya existe la tarea
if ! crontab -l 2>/dev/null | grep -q "/scripts/backup_db.sh"; then
    # Añadir al crontab
    (crontab -l 2>/dev/null; echo "${CRON_JOB}") | crontab -
    echo "Tarea de backup programada exitosamente"
else
    echo "La tarea de backup ya está programada"
fi

# Mostrar crontab actual
echo "=== Crontab actual ==="
crontab -l
