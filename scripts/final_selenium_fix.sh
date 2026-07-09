#!/bin/bash
# Método simple: usar sed para insertar después de patrón

# Backup
cp /app/ebay_stealth_scraper.py /app/ebay_stealth_scraper.py.bak6

# Crear archivo con el código a insertar
cat > /tmp/selenium.txt << 'SELCODE'

        # ===== SELENIUM (NAVEGADOR REAL) =====
        try:
            log("IMG", "Selenium...")
            driver.get(img_url)
            time.sleep(3)
            imgs = driver.find_elements(By.XPATH, "//img")
            if imgs:
                b64 = imgs[0].screenshot_as_base64
                if b64:
                    fn = f"{orden_id}_{tipo}.png"
                    folder = "productos" if tipo == "producto" else "receipts"
                    url = upload_to_supabase_storage(b64, fn, folder)
                    if url:
                        log("IMG", f"OK Sel: {url[:40]}...")
                        return url
        except Exception as se:
            log("WARN", f"Selenium: {se}")
        # ===== END SELENIUM =====
SELCODE

# Insertar después de "try:" dentro de la función
sed -i '/def descargar_y_subir_imagen/,/# =+/{/try:/{r /tmp/selenium.txt
d}}' /app/ebay_stealth_scraper.py

echo "Listo"
grep -c "driver.get" /app/ebay_stealth_scraper.py