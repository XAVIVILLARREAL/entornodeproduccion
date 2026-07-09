#!/bin/bash
# Script simple para agregar Selenium

# Copiar archivo del contenedor
docker cp ebay_stealth_bot:/app/ebay_stealth_scraper.py /tmp/scraper_local.py

# Modificar con Python
python3 << 'PYEND'
with open('/tmp/scraper_local.py', 'r') as f:
    c = f.read()

# Agregar Selenium después del try:
old = '''try:
        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")'''

new = '''try:
        # SELENIUM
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
                        log("IMG", f"OK Sel: {url[:40]}...")
                        return url
        except Exception as se:
            log("WARN", f"Sel: {se}")
        # END SELENIUM
        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")'''

if old in c:
    c = c.replace(old, new)
    with open('/tmp/scraper_local.py', 'w') as f:
        f.write(c)
    print("OK")
else:
    print("NOT FOUND")
PYEND

# Copiar de vuelta
docker cp /tmp/scraper_local.py ebay_stealth_bot:/app/ebay_stealth_scraper.py

# Verificar
docker exec ebay_stealth_bot grep -c "driver.get" /app/ebay_stealth_scraper.py