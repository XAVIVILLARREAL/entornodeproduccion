#!/usr/bin/env python3
"""Script simple para insertar Selenium"""

with open('/app/ebay_stealth_scraper.py', 'r') as f:
    content = f.read()

# Verificar que la función existe
if 'def descargar_y_subir_imagen(driver,' not in content:
    print("ERROR: función no encontrada")
    exit(1)

# Código a insertar
selenium_code = '''
        # ==== SELENIUM ====
        try:
            log("IMG", "Selenium...")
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
            log("WARN", f"Sel: {se}")
        # ==== END SELENIUM ====
'''

# Encontrar y reemplazar el try: en la función
# Buscar patrón: después de "try:" que viene después de "def descargar_y_subir_imagen(driver,"
old_pattern = 'try:\n        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")'
new_pattern = 'try:' + selenium_code + '        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")'

if old_pattern in content:
    content = content.replace(old_pattern, new_pattern)
    print("OK: Patrón encontrado y reemplazado")
else:
    print("WARNING: Patrón no encontrado, intentando alternativo...")
    # Intentar otro patrón
    old2 = 'try:\n        log("IMG"'
    if old2 in content:
        # Solo insertar antes de log
        content = content.replace(old2, 'try:\n' + selenium_code + '        log("IMG"')
        print("OK: Patrón alternativo usado")
    else:
        print("ERROR: No se encontró ningún patrón")
        exit(1)

with open('/app/ebay_stealth_scraper.py', 'w') as f:
    f.write(content)

print("Listo!")