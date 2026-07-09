#!/usr/bin/env python3
"""Script para modificar el archivo línea por línea"""

# Leer archivo
with open('/app/ebay_stealth_scraper.py', 'r') as f:
    lines = f.readlines()

new_lines = []
insert_done = False

for i, line in enumerate(lines):
    new_lines.append(line)
    
    # Después de la línea 597 (índice 596) que es "try:", insertar código
    if i == 597 and not insert_done:  # Después de "try:"
        selenium_block = '''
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
'''
        new_lines.append(selenium_block)
        insert_done = True
        print(f"✅ Insertado en línea {i+2}")

# Guardar
with open('/app/ebay_stealth_scraper.py', 'w') as f:
    f.writelines(new_lines)

print("✅ Archivo guardado!")

# Verificar
with open('/app/ebay_stealth_scraper.py', 'r') as f:
    content = f.read()

if 'driver.get(img_url)' in content:
    print("✅ Selenium VERIFICADO!")
else:
    print("❌ Selenium NO encontrado")