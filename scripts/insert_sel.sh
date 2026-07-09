#!/bin/bash
# Insertar código de Selenium después de la línea 594

# Backup
cp /app/ebay_stealth_scraper.py /app/ebay_stealth_scraper.py.bak5

# Crear archivo temporal con el código a insertar
cat > /tmp/selenium_code.txt << 'SELENIUM'
        # ===== SELENIUM METHOD =====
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
SELENIUM

# Insertar después de la línea 598 (después del primer try:)
sed -i '598r /tmp/selenium_code.txt' /app/ebay_stealth_scraper.py

echo "✅ Código de Selenium insertado!"

# Verificar
grep -c "driver.get(img_url)" /app/ebay_stealth_scraper.py