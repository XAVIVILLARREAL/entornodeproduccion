#!/usr/bin/env python3
"""Restaurar archivo original desde backup y aplicar fix correctamente"""

import subprocess

# Primero verificar cuántas líneas tiene el archivo actual
result = subprocess.run(['wc', '-l', '/app/ebay_stealth_scraper.py'], capture_output=True, text=True)
print(f"Líneas actuales: {result.stdout.strip()}")

# Si tiene más de 1000 líneas, algo está mal - restaurar desde original path
if int(result.stdout.split()[0]) > 1000:
    print("ERROR: Archivo corrupto, necesita restauración manual")
else:
    print("OK")