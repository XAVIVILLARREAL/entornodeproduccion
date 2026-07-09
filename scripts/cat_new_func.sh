#!/bin/bash
# Crear el nuevo archivo con la función modificada
# Primero, mostrar las primeras líneas de la función actual

echo "=== FUNCIÓN ACTUAL ==="
sed -n '594,596p' /app/ebay_stealth_scraper.py

echo ""
echo "=== INTENTANDO REEMPLAZAR ==="

# Usar awk para reemplazar la línea específica
awk '
/def descargar_y_subir_imagen\(img_url,/ {
    print "def descargar_y_subir_imagen(driver, img_url, orden_id, tipo=\"producto\"):"
    next
}
{ print }
' /app/ebay_stealth_scraper.py > /tmp/new_scraper.py

# Verificar
echo "=== NUEVA FUNCIÓN ==="
grep "def descargar_y_subir_imagen" /tmp/new_scraper.py

# Copiar si cambió
if grep -q "def descargar_y_subir_imagen(driver," /tmp/new_scraper.py; then
    cp /tmp/new_scraper.py /app/ebay_stealth_scraper.py
    echo "✅ Archivo actualizado!"
else
    echo "❌ No se pudo actualizar"
fi