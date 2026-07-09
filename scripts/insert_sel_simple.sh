#!/bin/bash
# Insertar Selenium después del try: en la función

# Leer el archivo completo
cat /app/ebay_stealth_scraper.py | while IFS= read -r line; do
    echo "$line"
    # Si esta línea contiene "try:" dentro de la función
    if [[ "$line" == *"try:"* ]] && [[ -z "$in_func" ]] || [[ "$in_func" == "1" ]]; then
        if [[ "$line" == "    try:" ]]; then
            echo '        # ===== SELENIUM =====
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
        # ===== END SELENIUM ====='
            in_func="done"
        fi
    fi
    if [[ "$line" == "def descargar_y_subir_imagen"* ]]; then
        in_func="1"
    fi
done > /tmp/new_scraper.py

cp /tmp/new_scraper.py /app/ebay_stealth_scraper.py
grep -c "driver.get" /app/ebay_stealth_scraper.py