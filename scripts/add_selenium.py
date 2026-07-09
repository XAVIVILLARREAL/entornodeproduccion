#!/usr/bin/env python3
"""Script para agregar la lógica de Selenium a la función de descarga de imágenes"""

import re

# Leer el archivo
with open('/app/ebay_stealth_scraper.py', 'r', encoding='utf-8') as f:
    content = f.read()

# Código de Selenium a agregar después del docstring
selenium_code = '''
        # ==========================================
        # MÉTODO CON SELENIUM (NAVEGADOR REAL)
        # ==========================================
        try:
            log("IMG", f"Navegando a URL de imagen con Selenium...")
            
            # Navegar a la URL usando el driver (navegador real)
            driver.get(img_url)
            
            # Esperar a que cargue la página (3 segundos para páginas dinámicas)
            time.sleep(3)
            
            # Buscar la imagen principal con múltiples selectores para eBay
            img_element = None
            selectors = [
                "//img[@class='ux-image-magnify__image']",  # eBay zoom
                "//img[@class='vi-image-gallery__image--main']",  # eBay gallery
                "//img[contains(@class,'image')]",  # Generic image
                "//img[contains(@src,'ebayimg')]",  # eBay CDN images
                "//img"  # Any image
            ]
            
            for selector in selectors:
                try:
                    elements = driver.find_elements(By.XPATH, selector)
                    if elements:
                        img_element = elements[0]
                        log("IMG", f"Imagen encontrada con selector: {selector}")
                        break
                except:
                    continue
            
            if not img_element:
                log("WARN", f"No se encontró imagen en {img_url}, intentando fallback...")
                raise Exception("No se encontró imagen con Selenium")
            
            # Esperar a que la imagen esté visible
            try:
                WebDriverWait(driver, 10).until(
                    EC.visibility_of(img_element)
                )
            except:
                pass
            
            # Tomar captura de pantalla del elemento imagen
            img_base64 = img_element.screenshot_as_base64
            
            if img_base64:
                log("IMG", f"✅ Captura de pantalla tomada exitosamente")
                # Determinar extensión
                ext = 'png'  # Screenshots son PNG
                filename = f"{orden_id}_{tipo}.{ext}"
                
                # Subir a Supabase Storage
                folder = "productos" if tipo == "producto" else "receipts"
                url = upload_to_supabase_storage(img_base64, filename, folder)
                
                if url:
                    log("IMG", f"✅ Imagen subida: {url[:60]}...")
                    return url
        except Exception as e:
            log("WARN", f"Selenium falló: {e}")
'''

# Buscar el try block actual y reemplazarlo
# Patrón: después del primer "try:" en la función
pattern = r'(def descargar_y_subir_imagen\(driver,.*?\n\s+"""[^"]+""")\s*\n(\s+try:\s*\n\s+log\("IMG",[^)]+\)\s*\n\s+response = requests\.get\()'

replacement = r'\1\n' + selenium_code.strip() + r'\n        except Exception as selenium_error:\n            log("WARN", f"Selenium falló: {selenium_error}")\n        \2'

new_content = re.sub(pattern, replacement, content, flags=re.DOTALL)

if new_content == content:
    print("⚠️ No se encontró el patrón exacto, intentando método alternativo...")
    # Método alternativo: buscar y reemplazar el bloque try con requests
    try_block = '''try:
        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")

        headers = {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            'Accept': 'image/webp,image/apng,image/*,*/*;q=0.8',
            'Referer': 'https://www.ebay.com/'
        }
        response = requests.get(img_url, headers=headers, timeout=15)'''
    
    if try_block in content:
        new_content = content.replace(try_block, 
            '''try:
        log("IMG", f"Descargando imagen para {orden_id} ({tipo}) con Selenium...")
        
        # Usar Selenium (navegador real)
        try:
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
                        log("IMG", f"✅ Imagen subida: {url[:60]}...")
                        return url
        except Exception as selenium_err:
            log("WARN", f"Selenium falló: {selenium_err}")
        
        # Fallback a requests
        log("IMG", f"Intentando método alternativo...")
        headers = {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            'Accept': 'image/webp,image/apng,image/*,*/*;q=0.8',
            'Referer': 'https://www.ebay.com/'
        }
        response = requests.get(img_url, headers=headers, timeout=15)'''
    else:
        print("❌ No se pudo encontrar el bloque try")
        new_content = content

# Guardar
with open('/app/ebay_stealth_scraper.py', 'w', encoding='utf-8') as f:
    f.write(new_content)

print("✅ Código de Selenium agregado!")

# Verificar que se agregó
with open('/app/ebay_stealth_scraper.py', 'r', encoding='utf-8') as f:
    verify = f.read()
    
if 'driver.get(img_url)' in verify:
    print("✅ VERIFICADO: Selenium driver.get() agregado")
else:
    print("❌ WARNING: Selenium no se agregó correctamente")