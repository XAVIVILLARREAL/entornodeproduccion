#!/usr/bin/env python3
"""Script para modificar el bot de eBay y agregar soporte de Selenium para imágenes"""

import re

# Nueva función que usa Selenium
NEW_IMG_FUNC = '''
# ==========================================
# DESCARGA IMAGEN MEJORADA CON SELENIUM
# ==========================================
def descargar_y_subir_imagen(driver, img_url, orden_id, tipo="producto"):
    """Descarga imagen usando Selenium y la sube a Supabase Storage"""
    if not img_url or not img_url.startswith('http'):
        log("IMG", f"URL inválida para {orden_id}")
        return ""

    try:
        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")

        # Verificar que tenemos el driver
        if not driver:
            log("ERR-IMG", "Driver no disponible, usando método alternativo")
            return _descargar_img_fallback(img_url, orden_id, tipo)

        # Navegar a la URL de la imagen usando el driver
        driver.get(img_url)
        
        # Esperar a que cargue la imagen
        time.sleep(2)
        
        # Buscar la imagen principal (eBay usa diferentes selectores)
        img_element = None
        
        # Intentar múltiples selectores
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
                    break
            except:
                continue
        
        if not img_element:
            log("WARN", f"No se encontró imagen en {img_url}")
            return _descargar_img_fallback(img_url, orden_id, tipo)
        
        # Esperar a que la imagen esté visible
        try:
            WebDriverWait(driver, 10).until(
                EC.visibility_of(img_element)
            )
        except:
            pass
        
        # Tomar captura de pantalla del elemento
        img_base64 = img_element.screenshot_as_base64
        
        if not img_base64:
            log("WARN", f"Captura de pantalla falló para {orden_id}")
            return _descargar_img_fallback(img_url, orden_id, tipo)
        
        # Determinar extensión
        ext = 'png'  # Default since we're screenshotting
        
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
    """Método alternativo si Selenium falla"""
    try:
        log("IMG", f"Intentando método alternativo para {orden_id}...")
        
        headers = {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/134.0.0.0 Safari/537.36',
            'Accept': 'image/webp,image/apng,image/*,*/*;q=0.8',
            'Accept-Language': 'en-US,en;q=0.9',
            'Referer': 'https://www.ebay.com/'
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

def main():
    # Leer el archivo original
    with open('/app/ebay_stealth_scraper.py', 'r', encoding='utf-8') as f:
        content = f.read()
    
    # Buscar y reemplazar la función descargar_y_subir_imagen
    # Patrón para encontrar la función completa
    pattern = r'# =+\n# .{0,50}DESCARGAR Y SUBIR IMAGEN\n =+\ndef descargar_y_subir_imagen\([^)]+\):.*?(?=\n# =|\n\n# =|\Z)'
    
    # Reemplazar
    new_content = re.sub(pattern, NEW_IMG_FUNC.strip(), content, flags=re.DOTALL)
    
    # Ahora buscar la llamada a la función y agregar el driver
    # La llamada actual es: descargar_y_subir_imagen(compra['imagen_producto_url'], compra.get('orden_id', ''))
    # Debe ser: descargar_y_subir_imagen(driver, compra['imagen_producto_url'], compra.get('orden_id', ''))
    
    old_call = "descargar_y_subir_imagen(\n                            compra['imagen_producto_url'],\n                            compra.get('orden_id', '')\n                        )"
    
    new_call = "descargar_y_subir_imagen(\n                            driver,\n                            compra['imagen_producto_url'],\n                            compra.get('orden_id', '')\n                        )"
    
    new_content = new_content.replace(old_call, new_call)
    
    # Escribir el archivo modificado
    with open('/app/ebay_stealth_scraper.py', 'w', encoding='utf-8') as f:
        f.write(new_content)
    
    print("✅ Bot modificado exitosamente!")

if __name__ == "__main__":
    main()