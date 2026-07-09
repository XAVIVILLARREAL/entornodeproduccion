#!/bin/bash
# Usar sed para reemplazar directamente en el contenedor
set -x

# Crear backup
cp /app/ebay_stealth_scraper.py /app/ebay_stealth_scraper.py.bak3

# Reemplazar la firma de la función (línea 594)
sed -i '594s/def descargar_y_subir_imagen(img_url,/def descargar_y_subir_imagen(driver, img_url,/' /app/ebay_stealth_scraper.py

# Reemplazar las llamadas (todas las que no tengan driver ya)
# Solo reemplazar donde NO hay driver antes
sed -i '/descargar_y_subir_imagen(/s/descargar_y_subir_imagen(/descargar_y_subir_imagen(driver,/g' /app/ebay_stealth_scraper.py

# Verificar
echo "=== VERIFICACION ==="
grep -n "def descargar_y_subir_imagen" /app/ebay_stealth_scraper.py
grep -n "descargar_y_subir_imagen(driver," /app/ebay_stealth_scraper.py | wc -l
echo "llamadas actualizadas"