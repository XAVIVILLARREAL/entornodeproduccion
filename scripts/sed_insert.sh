#!/bin/bash
# Usar sed para insertar después de la línea 598 (try:)
sed -i '598a\        log("IMG", "SELENIUM...")\n        driver.get(img_url)' /app/ebay_stealth_scraper.py

# Verificar
grep -n "driver.get" /app/ebay_stealth_scraper.py