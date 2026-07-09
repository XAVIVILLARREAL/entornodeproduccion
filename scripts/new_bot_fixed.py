#!/usr/bin/env python3
"""Script para modificar el bot de eBay"""

# Leer archivo
with open('/app/ebay_stealth_scraper.py', 'r') as f:
    content = f.read()

# Agregar Selenium después del try en la función
old = 'try:\n        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")\n\n        # Descargar imagen'
new = '''try:
        # SELENIUM: navegar con navegador real
        try:
            log("IMG", "Navegando con Selenium...")
            driver.get(img_url)
            time.sleep(3)
            imgs = driver.find_elements(By.XPATH, "//img")
            if imgs:
                b64 = imgs[0].screenshot_as_base64
                if b64:
                    fn = f"{orden_id}_{tipo}.png"
                    url = upload_to_supabase_storage(b64, fn, "productos")
                    if url:
                        log("IMG", f"OK: {url[:40]}")
                        return url
        except Exception as se:
            log("WARN", f"Selenium: {se}")

        # Fallback
        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")

        # Descargar imagen'''

if old in content:
    content = content.replace(old, new)
    with open('/app/ebay_stealth_scraper.py', 'w') as f:
        f.write(content)
    print("SUCCESS")
else:
    print("PATTERN_NOT_FOUND")