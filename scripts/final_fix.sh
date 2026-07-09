#!/bin/bash
# Script final para modificar el bot con sed

# Crear backup
cp /app/ebay_stealth_scraper.py /app/ebay_stealth_scraper.py.bak2

# Cambiar la firma de la función
sed -i 's/def descargar_y_subir_imagen(img_url,/def descargar_y_subir_imagen(driver, img_url,/' /app/ebay_stealth_scraper.py

# Cambiar todas las llamadas (excepto la definición)
sed -i 's/descargar_y_subir_imagen(/descargar_y_subir_imagen(driver,/g' /app/ebay_stealth_scraper.py

# Verificar
echo "=== Verificación ==="
grep "def descargar_y_subir_imagen" /app/ebay_stealth_scraper.py
echo "---"
grep -c "descargar_y_subir_imagen(driver," /app/ebay_stealth_scraper.py
echo "llamadas con driver"