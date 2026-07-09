#!/bin/bash
# Debug directo
python3 /app/ebay_stealth_scraper.py 2>&1 | head -20 || echo "No error"

# Ver línea específica
grep -n "def descargar_y_subir_imagen" /app/ebay_stealth_scraper.py

# Ver si hay 8 espacios antes de try
sed -n '598,600p' /app/ebay_stealth_scraper.py | cat -A