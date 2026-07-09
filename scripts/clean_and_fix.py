#!/usr/bin/env python3
"""Limpiar líneas problemáticas y agregar Selenium en la función correcta"""

with open('/app/ebay_stealth_scraper.py', 'r') as f:
    lines = f.readlines()

# Encontrar y limpiar líneas problemáticas después de try: en línea 206
new_lines = []
i = 0
while i < len(lines):
    line = lines[i]
    
    # Si encontramos la línea problemática
    if '        # SELENIUM TEST' in line:
        # Saltar esta línea y la siguiente (driver.get)
        i += 2
        continue
    
    new_lines.append(line)
    i += 1

content = ''.join(new_lines)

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
    print("OK - Selenium agregado en función correcta")
else:
    print("WARNING - Patrón no encontrado")

with open('/app/ebay_stealth_scraper.py', 'w') as f:
    f.write(content)

print("Listo")