#!/usr/bin/env python3
"""Script para modificar directamente el archivo"""

with open('/app/ebay_stealth_scraper.py', 'r') as f:
    lines = f.readlines()

# Buscar la línea con "try:" después de "def descargar_y_subir_imagen(driver,"
in_func = False
inserted = False
new_lines = []

for i, line in enumerate(lines):
    # Si encontramos la función
    if 'def descargar_y_subir_imagen(driver,' in line:
        in_func = True
        new_lines.append(line)
        continue
    
    # Si estamos en la función y encontramos "try:"
    if in_func and '    try:' in line and not inserted:
        new_lines.append(line)
        # Insertar código de Selenium después
        selenium_code = [
            '        # SELENIUM: navegador real\n',
            '        try:\n',
            '            log("IMG", "Navegando con Selenium...")\n',
            '            driver.get(img_url)\n',
            '            time.sleep(3)\n',
            '            imgs = driver.find_elements(By.XPATH, "//img")\n',
            '            if imgs:\n',
            '                b64 = imgs[0].screenshot_as_base64\n',
            '                if b64:\n',
            '                    fn = f"{orden_id}_{tipo}.png"\n',
            '                    url = upload_to_supabase_storage(b64, fn, "productos")\n',
            '                    if url:\n',
            '                        log("IMG", f"OK: {url[:40]}")\n',
            '                        return url\n',
            '        except Exception as se:\n',
            '            log("WARN", f"Selenium: {se}")\n',
        ]
        new_lines.extend(selenium_code)
        inserted = True
        in_func = False
        continue
    
    new_lines.append(line)

# Guardar
with open('/app/ebay_stealth_scraper.py', 'w') as f:
    f.writelines(new_lines)

print(f"Inserted: {inserted}, Total lines: {len(new_lines)}")