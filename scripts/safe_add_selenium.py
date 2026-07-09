#!/usr/bin/env python3
"""Script seguro para agregar Selenium"""

with open('/app/ebay_stealth_scraper.py', 'r') as f:
    lines = f.readlines()

new_lines = []
added = False

for i, line in enumerate(lines):
    new_lines.append(line)
    
    # Después de la línea "try:" que viene después de "def descargar_y_subir_imagen"
    if 'def descargar_y_subir_imagen(driver,' in line:
        # Marcar que estamos en la función
        in_func = True
    
    # Insertar después del try: dentro de la función
    if in_func and '    try:' in line and not added:
        # Agregar bloque de Selenium
        new_lines.append('        # ==== SELENIUM ====\n')
        new_lines.append('        try:\n')
        new_lines.append('            log("IMG", "Selenium...")\n')
        new_lines.append('            driver.get(img_url)\n')
        new_lines.append('            time.sleep(3)\n')
        new_lines.append('            imgs = driver.find_elements(By.XPATH, "//img")\n')
        new_lines.append('            if imgs:\n')
        new_lines.append('                b64 = imgs[0].screenshot_as_base64\n')
        new_lines.append('                if b64:\n')
        new_lines.append('                    fn = f"{orden_id}_{tipo}.png"\n')
        new_lines.append('                    url = upload_to_supabase_storage(b64, fn, "productos")\n')
        new_lines.append('                    if url:\n')
        new_lines.append('                        log("IMG", f"OK: {url[:40]}")\n')
        new_lines.append('                        return url\n')
        new_lines.append('        except Exception as se:\n')
        new_lines.append('            log("WARN", f"Sel: {se}")\n')
        new_lines.append('        # ==== END SELENIUM ====\n')
        added = True
        in_func = False
        print("OK: Selenium agregado!")

with open('/app/ebay_stealth_scraper.py', 'w') as f:
    f.writelines(new_lines)