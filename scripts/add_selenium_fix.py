#!/usr/bin/env python3
"""Agregar Selenium a la función descargar_y_subir_imagen"""

with open('/app/ebay_stealth_scraper.py', 'r') as f:
    content = f.read()

# Patrón a buscar: después de try: y antes de log en la función
old = '''    try:
        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")

        # Descargar imagen
        headers = {'''

new = '''    try:
        # NAVEGAR CON SELENIUM PARA OBTENER IMAGEN REAL
        log("IMG", f"Intentando con Selenium para {orden_id}...")
        driver.get(img_url)
        time.sleep(3)
        imgs = driver.find_elements(By.XPATH, "//img[@src]")
        for img in imgs[:3]:
            try:
                src = img.get_attribute('src')
                if src and ('http' in src):
                    img_b64 = img.screenshot_as_base64
                    if img_b64:
                        fn = f"{orden_id}_{tipo}.png"
                        url = upload_to_supabase_storage(img_b64, fn, "productos")
                        if url:
                            log("IMG", f"OK Selenium: {url[:50]}...")
                            return url
            except: pass

        log("IMG", f"Fallback requests para {orden_id}...")

        # Descargar imagen con requests (fallback)
        headers = {'''

if old in content:
    content = content.replace(old, new)
    with open('/app/ebay_stealth_scraper.py', 'w') as f:
        f.write(content)
    print("OK - Selenium agregado")
else:
    print("ERROR - Patrón no encontrado")