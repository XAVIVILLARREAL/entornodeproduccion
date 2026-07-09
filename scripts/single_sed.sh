#!/bin/bash
# Usar sed con un patrón muy específico

# Agregar Selenium después de "try:\n        log"
sed -i '/def descargar_y_subir_imagen/,/# =+/{s/try:\n        log("IMG"/try:\n        log("IMG", "SELENIUM...")\n        driver.get(img_url)\n        log("IMG"/}' /app/ebay_stealth_scraper.py

# Verificar
grep -n "driver.get" /app/ebay_stealth_scraper.py