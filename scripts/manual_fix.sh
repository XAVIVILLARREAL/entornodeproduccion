#!/bin/bash
# Modificar directamente el archivo

# 1. Crear backup
cp /app/ebay_stealth_scraper.py /app/ebay_stealth_scraper.py.bak

# 2. Modificar la firma de la función (línea 594)
sed -i 's/def descargar_y_subir_imagen(img_url, orden_id,/def descargar_y_subir_imagen(driver, img_url, orden_id,/' /app/ebay_stealth_scraper.py

# 3. Modificar la llamada a la función (líneas 800-806)
sed -i "s/descargar_y_subir_imagen(/descargar_y_subir_imagen(driver,/g" /app/ebay_stealth_scraper.py

# 4. Verificar cambios
grep -n "def descargar_y_subir_imagen" /app/ebay_stealth_scraper.py
grep -n "driver," /app/ebay_stealth_scraper.py | grep descargar