#!/bin/bash
# Script para configurar CORS en MinIO para permitir uploads desde el navegador

# Configuración
MINIO_ENDPOINT="nube.xtremediagnostics.com"
BUCKET="cotizaciones-xtreme"
ACCESS_KEY="PMVOF73TI5D7H0HQ0PX3"
SECRET_KEY="GyQgYLdOu8jp2KzAl58vy92EqTPS7DA+0KpiUz2l"

# CORS Policy para permitir uploads desde cualquier origen
cat > /tmp/cors-policy.json << 'EOF'
{
  "CORSRules": [
    {
      "AllowedOrigins": ["*"],
      "AllowedMethods": ["GET", "PUT", "POST", "DELETE"],
      "AllowedHeaders": ["*"],
      "ExposeHeaders": ["ETag", "Content-Length", "Content-Type"],
      "MaxAgeSeconds": 3600
    }
  ]
}
EOF

# Aplicar CORS al bucket usando mc (si está disponible)
if command -v mc &> /dev/null; then
    mc alias set local https://${MINIO_ENDPOINT} ${ACCESS_KEY} ${SECRET_KEY}
    mc cors set local/${BUCKET} /tmp/cors-policy.json
    echo "CORS configurado exitosamente"
else
    echo "mc no disponible, intentando con curl directo a MinIO API"
    
    # Intentar configurar CORS directamente vía API de MinIO
    curl -X PUT "https://${MINIO_ENDPOINT}/${BUCKET}/?cors" \
        -H "Content-Type: application/xml" \
        -u "${ACCESS_KEY}:${SECRET_KEY}" \
        --data-binary @/tmp/cors-policy.xml
fi

echo "Script completado"