#!/usr/bin/env python3
"""Script para reemplazar completamente la función de descarga de imágenes"""

# Leer el archivo
with open('/app/ebay_stealth_scraper.py', 'r', encoding='utf-8') as f:
    content = f.read()

# Nueva función con Selenium
new_func = '''# ==========================================
# DESCARGAR Y SUBIR IMAGEN (CON SELENIUM)
# ==========================================
def descargar_y_subir_imagen(driver, img_url, orden_id, tipo="producto"):
    """Descarga imagen usando Selenium (navegador real) y la sube a Supabase Storage"""
    if not img_url or not img_url.startswith('http'):
        log("IMG", f"URL inválida para {orden_id}")
        return ""

    try:
        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")

        # Verificar que tenemos el driver
        if not driver:
            log("ERR-IMG", "Driver no disponible, usando método alternativo")
            return _descargar_img_fallback(img_url, orden_id, tipo)

        # Navegar a la URL de la imagen usando el driver (navegador real)
        driver.get(img_url)
        
        # Esperar a que cargue la imagen (3 segundos para páginas dinámicas)
        time.sleep(3)
        
        # Buscar la imagen principal con múltiples selectores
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
            log("WARN", f"No se encontró imagen en {img_url}, usando fallback")
            return _descargar_img_fallback(img_url, orden_id, tipo)
        
        # Esperar a que la imagen esté visible
        try:
            WebDriverWait(driver, 10).until(
                EC.visibility_of(img_element)
            )
        except:
            pass
        
        # Tomar captura de pantalla del elemento imagen
        img_base64 = img_element.screenshot_as_base64
        
        if not img_base64:
            log("WARN", f"Captura de pantalla falló para {orden_id}")
            return _descargar_img_fallback(img_url, orden_id, tipo)
        
        # Determinar extensión (PNG porque es screenshot)
        ext = 'png'
        filename = f"{orden_id}_{tipo}.{ext}"

        # Subir a Supabase Storage
        folder = "productos" if tipo == "producto" else "receipts"
        url = upload_to_supabase_storage(img_base64, filename, folder)

        if url:
            log("IMG", f"✅ Imagen subida: {url[:60]}...")
            return url
        else:
            log("ERR-IMG", f"Upload falló para {orden_id}")
            return ""

    except Exception as e:
        log("ERR-IMG", f"Error procesando imagen: {e}")
        return _descargar_img_fallback(img_url, orden_id, tipo)


def _descargar_img_fallback(img_url, orden_id, tipo="producto"):
    """Método alternativo mejorado si Selenium falla"""
    try:
        log("IMG", f"Intentando método alternativo para {orden_id}...")
        
        headers = {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/134.0.0.0 Safari/537.36',
            'Accept': 'image/webp,image/apng,image/*,*/*;q=0.8',
            'Accept-Language': 'en-US,en;q=0.9',
            'Referer': 'https://www.ebay.com/',
            'sec-fetch-dest': 'image',
            'sec-fetch-mode': 'no-cors',
            'sec-fetch-site': 'same-origin'
        }
        
        response = requests.get(img_url, headers=headers, timeout=15, allow_redirects=True)
        
        if response.status_code == 200 and len(response.content) > 1000:
            img_base64 = base64.b64encode(response.content).decode('utf-8')
            
            content_type = response.headers.get('content-type', 'image/jpeg')
            ext = content_type.split('/')[-1].split(';')[0]
            if ext not in ['jpg', 'jpeg', 'png', 'gif', 'webp']:
                ext = 'jpg'
            
            filename = f"{orden_id}_{tipo}.{ext}"
            folder = "productos" if tipo == "producto" else "receipts"
            url = upload_to_supabase_storage(img_base64, filename, folder)
            
            if url:
                log("IMG", f"✅ Fallback exitoso: {url[:60]}...")
                return url
        
        log("WARN", f"Ambos métodos fallaron para {orden_id}")
        return ""
        
    except Exception as e:
        log("ERR-IMG", f"Fallback también falló: {e}")
        return ""

'''

# Buscar el inicio de la función original (línea con "# ==========================================\n# ...DESCARGAR Y SUBIR IMAGEN")
# y el final (antes de "# ==========================================\n# ...MATCH CON CATÁLOGO")
import re

# Patrón para encontrar toda la función original
pattern = r'# =+\n# .{0,50}DESCARGAR Y SUBIR IMAGEN\n =+\ndef descargar_y_subir_imagen\([^)]+\):.*?(?=\n# =+\n# .{0,50}(?:MATCH|match))'

# Reemplazar
new_content = re.sub(pattern, new_func.strip(), content, flags=re.DOTALL)

if new_content == content:
    print("⚠️ No se encontró el patrón exacto, intentando otro método...")
    # Método alternativo: buscar por líneas específicas
    lines = content.split('\n')
    new_lines = []
    skip = False
    for i, line in enumerate(lines):
        if 'DESCARGAR Y SUBIR IMAGEN' in line and '===' in line:
            skip = True
            new_lines.append(new_func)
            continue
        if skip and 'MATCH CON CAT' in line and '===' in line:
            skip = False
        if not skip:
            new_lines.append(line)
    new_content = '\n'.join(new_lines)

# Guardar
with open('/app/ebay_stealth_scraper.py', 'w', encoding='utf-8') as f:
    f.write(new_content)

print("✅ Función reemplazada exitosamente!")

# Ahora actualizar la llamada para incluir driver
with open('/app/ebay_stealth_scraper.py', 'r', encoding='utf-8') as f:
    content = f.read()

# Buscar la llamada y agregar driver
if 'descargar_y_subir_imagen(\n                            compra' in content:
    content = content.replace(
        'descargar_y_subir_imagen(\n                            compra[\'imagen_producto_url\'],\n                            compra.get(\'orden_id\', \'\')',
        'descargar_y_subir_imagen(\n                            driver,\n                            compra[\'imagen_producto_url\'],\n                            compra.get(\'orden_id\', \'\')'
    )
    with open('/app/ebay_stealth_scraper.py', 'w', encoding='utf-8') as f:
        f.write(content)
    print("✅ Llamada actualizada con driver!")

# Verificar
with open('/app/ebay_stealth_scraper.py', 'r', encoding='utf-8') as f:
    final_content = f.read()

if 'def descargar_y_subir_imagen(driver,' in final_content:
    print("✅ VERIFICADO: Función ahora tiene parámetro 'driver'")
else:
    print("❌ ERROR: Función no tiene parámetro 'driver'")