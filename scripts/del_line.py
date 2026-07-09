#!/usr/bin/env python3
"""Eliminar línea específica con driver.get(img_url) después de try:"""

with open('/app/ebay_stealth_scraper.py', 'r') as f:
    content = f.read()

# Buscar y eliminar el patrón problemático
# "try:\n        driver.get(img_url)\n" en el contexto de login
import re

# Patrón: después de "try:" viene una línea con solo "driver.get(img_url)" sin indentación de 8 espacios
content = re.sub(r'try:\n        driver\.get\(img_url\)\n', 'try:\n', content)

with open('/app/ebay_stealth_scraper.py', 'w') as f:
    f.write(content)

print("OK")