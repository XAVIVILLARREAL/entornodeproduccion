#!/usr/bin/env python3
"""Script simple para agregar Selenium al try block"""

# Leer archivo
with open('/app/ebay_stealth_scraper.py', 'r', encoding='utf-8') as f:
    lines = f.readlines()

# Encontrar la función y modificarla
new_lines = []
in_func = False
func_start = False
added_selenium = False

for i, line in enumerate(lines):
    if 'def descargar_y_subir_imagen(driver,' in line:
        in_func = True
        new_lines.append(line)
        continue
    
    if in_func and not func_start and '"""' in line:
        new_lines.append(line)
        if line.count('"""') == 2:  # Docstring de una línea
            func_start = True
        continue
    
    if in_func and not func_start and i > 0 and '"""' in lines[i-1]:
        new_lines.append(line)
        func_start = True
        continue
    
    if in_func and func_start and 'try:' in line and not added_selenium:
        # Agregar código de Selenium antes del try
        new_lines.append('        # ===== SELENIUM METHOD =====\n')
        new_lines.append('        try:\n')
        new_lines.append('            log("IMG", "Intentando con Selenium (navegador real)...")\n')
        new_lines.append('            driver.get(img_url)\n')
        new_lines.append('            time.sleep(3)\n')
        new_lines.append('            elements = driver.find_elements(By.XPATH, "//img")\n')
        new_lines.append('            if elements:\n')
        new_lines.append('                img_base64 = elements[0].screenshot_as_base64\n')
        new_lines.append('                if img_base64:\n')
        new_lines.append('                    filename = f"{orden_id}_{tipo}.png"\n')
        new_lines.append('                    folder = "productos" if tipo == "producto" else "receipts"\n')
        new_lines.append('                    url = upload_to_supabase_storage(img_base64, filename, folder)\n')
        new_lines.append('                    if url:\n')
        new_lines.append('                        log("IMG", f"OK Selenium: {url[:50]}...")\n')
        new_lines.append('                        return url\n')
        new_lines.append('        except Exception as selenium_err:\n')
        new_lines.append('            log("WARN", f"Selenium falló: {selenium_err}")\n')
        new_lines.append('        # ===== END SELENIUM =====\n')
        new_lines.append('\n')
        added_selenium = True
        new_lines.append(line)
        continue
    
    # Terminar cuando llegamos a otra función
    if in_func and line.startswith('# =============') and 'MATCH' in line:
        in_func = False
        func_start = False
    
    new_lines.append(line)

# Guardar
with open('/app/ebay_stealth_scraper.py', 'w', encoding='utf-8') as f:
    f.writelines(new_lines)

print("✅ Código de Selenium agregado!")

# Verificar
with open('/app/ebay_stealth_scraper.py', 'r', encoding='utf-8') as f:
    content = f.read()

if 'driver.get(img_url)' in content:
    print("✅ VERIFICADO: driver.get() presente")
else:
    print("❌ ERROR: driver.get() no encontrado")