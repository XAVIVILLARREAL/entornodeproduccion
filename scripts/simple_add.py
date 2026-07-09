#!/usr/bin/env python3
"""Script simple"""

with open('/app/ebay_stealth_scraper.py', 'r') as f:
    content = f.read()

# Simple search
if 'def descargar_y_subir_imagen(driver,' in content:
    print("1. Función encontrada")
else:
    print("1. NO")
    exit()

if '    try:' in content:
    print("2. try: encontrado")
else:
    print("2. NO")

# Solo agregar después de "try:"
content = content.replace(
    '    try:\n        log("IMG"',
    '    try:\n        log("IMG", "SELENIUM...")\n        driver.get(img_url)\n        log("IMG"'
)

with open('/app/ebay_stealth_scraper.py', 'w') as f:
    f.write(content)

if 'driver.get(img_url)' in open('/app/ebay_stealth_scraper.py').read():
    print("3. OK driver.get agregado")
else:
    print("3. NO driver.get")