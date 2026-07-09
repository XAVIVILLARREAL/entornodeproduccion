#!/usr/bin/env python3
"""Crear archivo corregido con Selenium"""

# Leer archivo original
with open('scripts/ebay_stealth_scraper.py', 'r') as f:
    content = f.read()

# Eliminar línea problemática (línea con solo driver.get(img_url) sin indentación)
import re

# Patrón problemático: después de "try:" viene una línea vacía y luego "driver.get(img_url)" sin indentación
content = re.sub(r'try:\r?\n\s+driver\.get\(img_url\)\r?\n', 'try:\n', content)

# Ahora agregar Selenium correctamente en la función descargar_y_subir_imagen
old = '''    try:
        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")

        # Descargar imagen
        headers = {'''

new = '''    try:
        # INTENTAR CON SELENIUM PARA OBTENER IMAGEN REAL
        driver.get(img_url)
        time.sleep(3)
        imgs = driver.find_elements(By.XPATH, "//img[@src]")
        for img in imgs[:3]:
            try:
                src = img.get_attribute('src')
                if src and 'http' in src:
                    img_b64 = img.screenshot_as_base64
                    if img_b64:
                        fn = f"{orden_id}_{tipo}.png"
                        url = upload_to_supabase_storage(img_b64, fn, "productos")
                        if url:
                            log("IMG", f"OK Selenium: {url[:50]}...")
                            return url
            except: pass

        log("IMG", "Fallback requests...")

        # Descargar imagen con requests
        headers = {'''

if old in content:
    content = content.replace(old, new)
    print("OK - Selenium agregado correctamente")
else:
    print("WARNING - Patrón base no encontrado")

with open('scripts/ebay_stealth_scraper.py', 'w') as f:
    f.write(content)

print("Archivo guardado")