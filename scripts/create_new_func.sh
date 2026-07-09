#!/bin/bash
# Crear el nuevo archivo completo

# Head: primeras 593 líneas
head -n 593 /app/ebay_stealth_scraper.py > /app/new_scraper.py

# Agregar la nueva función
cat >> /app/new_scraper.py << 'ENDFUNC'

def descargar_y_subir_imagen(driver, img_url, orden_id, tipo="producto"):
    """Descarga imagen usando Selenium (navegador real) y la sube a Supabase Storage"""
    if not img_url or not img_url.startswith('http'):
        return ""

    try:
        log("IMG", f"Descargando imagen para {orden_id} ({tipo}) con Selenium...")

        # ===== SELENIUM METHOD (NAVEGADOR REAL) =====
        try:
            log("IMG", "Intentando con Selenium (navegador real)...")
            driver.get(img_url)
            time.sleep(3)
            elements = driver.find_elements(By.XPATH, "//img")
            if elements:
                img_base64 = elements[0].screenshot_as_base64
                if img_base64:
                    filename = f"{orden_id}_{tipo}.png"
                    folder = "productos" if tipo == "producto" else "receipts"
                    url = upload_to_supabase_storage(img_base64, filename, folder)
                    if url:
                        log("IMG", f"OK Selenium: {url[:50]}...")
                        return url
        except Exception as selenium_err:
            log("WARN", f"Selenium falló: {selenium_err}")
        # ===== END SELENIUM =====

        # Fallback: método original con requests
        log("IMG", "Usando fallback (requests)...")
        headers = {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
        }
        response = requests.get(img_url, headers=headers, timeout=15)

        if response.status_code != 200:
            log("WARN", f"Error descargando imagen: HTTP {response.status_code}")
            return ""

        img_base64 = base64.b64encode(response.content).decode('utf-8')
        content_type = response.headers.get('content-type', 'image/jpeg')
        ext = content_type.split('/')[-1].split(';')[0]
        if ext not in ['jpg', 'jpeg', 'png', 'gif', 'webp']:
            ext = 'jpg'

        filename = f"{orden_id}_{tipo}.{ext}"
        folder = "productos" if tipo == "producto" else "receipts"
        url = upload_to_supabase_storage(img_base64, filename, folder)

        log("IMG", f"OK Fallback: {url[:50]}...")
        return url

    except Exception as e:
        log("ERR-IMG", f"Error procesando imagen: {e}")
        return ""

ENDFUNC

# Tail: desde línea 641 (después de la función original) más 47 líneas de la nueva función
# Total: primero 593 + nueva función (~47 líneas) + resto desde 641
tail -n +641 /app/ebay_stealth_scraper.py >> /app/new_scraper.py

# Reemplazar el original
cp /app/new_scraper.py /app/ebay_stealth_scraper.py

echo "Done!"
grep -c "driver.get(img_url)" /app/ebay_stealth_scraper.py
grep -n "def descargar_y_subir_imagen" /app/ebay_stealth_scraper.py