#!/usr/bin/env python3
"""Corregir el archivo y agregar Selenium correctamente"""

with open('/app/ebay_stealth_scraper.py', 'r') as f:
    content = f.read()

# Eliminar líneas problemáticas
lines = content.split('\n')
new_lines = []
skip_next = 0

for i, line in enumerate(lines):
    if skip_next > 0:
        skip_next -= 1
        continue
    
    # Si encontramos las líneas problemáticas
    if '        # SELENIUM TEST' in line:
        # Saltar esta línea y la siguiente
        skip_next = 1
        continue
    
    new_lines.append(line)

content = '\n'.join(new_lines)

# Ahora agregar Selenium correctamente en la función
old = '''    try:
        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")

        # Descargar imagen
        headers = {'''

new = '''    try:
        # INTENTAR CON SELENIUM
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
                            log("IMG", f"OK: {url[:50]}...")
                            return url
            except: pass

        log("IMG", f"Fallback requests...")

        # Descargar imagen con requests
        headers = {'''

if old in content:
    content = content.replace(old, new)
    print("OK - Selenium agregado correctamente")
else:
    print("WARNING - Patrón no encontrado, pero archivo corregido")

with open('/app/ebay_stealth_scraper.py', 'w') as f:
    f.write(content)

print("Archivo guardado")