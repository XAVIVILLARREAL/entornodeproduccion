#!/usr/bin/env python3
"""Script para copiar archivo, modificarlo y copiarlo de vuelta"""

import subprocess
import os

# Primero, copiar el archivo del contenedor a local
print("1. Copiando archivo del contenedor...")
result = subprocess.run(
    ['docker', 'cp', 'ebay_stealth_bot:/app/ebay_stealth_scraper.py', '/tmp/scraper_copy.py'],
    capture_output=True, text=True
)
print(f"   Result: {result.returncode}")
if result.stderr:
    print(f"   Stderr: {result.stderr}")

# Ahora modificar el archivo local
print("2. Modificando archivo...")
with open('/tmp/scraper_copy.py', 'r', encoding='utf-8') as f:
    content = f.read()

# Encontrar y reemplazar la función
old_func = '''def descargar_y_subir_imagen(driver, img_url, orden_id, tipo="producto"):
    """Descarga imagen y la sube a Supabase Storage"""
    if not img_url or not img_url.startswith('http'):
        return ""

    try:
        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")

        # Descargar imagen
        headers = {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
        }
        response = requests.get(img_url, headers=headers, timeout=15)

        if response.status_code != 200:
            log("WARN", f"Error descargando imagen: HTTP {response.status_code}")
            return ""

        # Convertir a base64
        img_base64 = base64.b64encode(response.content).decode('utf-8')

        # Extraer extensiÃ³n del content-type
        content_type = response.headers.get('content-type', 'image/jpeg')
        ext = content_type.split('/')[-1].split(';')[0]
        if ext not in ['jpg', 'jpeg', 'png', 'gif', 'webp']:
            ext = 'jpg'

        filename = f"{orden_id}_{tipo}.{ext}"

        # Subir a Supabase Storage
        folder = "productos" if tipo == "producto" else "receipts"
        url = upload_to_supabase_storage(img_base64, filename, folder)

        log("IMG", f"âœ" Imagen subida: {url[:60]}...")
        return url

    except Exception as e:
        log("ERR-IMG", f"Error procesando imagen: {e}")
        return ""

# ==========================================
# ð" MATCH CON CATÃ"LOGO'''

new_func = '''def descargar_y_subir_imagen(driver, img_url, orden_id, tipo="producto"):
    """Descarga imagen usando Selenium (navegador real) y la sube a Supabase Storage"""
    if not img_url or not img_url.startswith('http'):
        return ""

    try:
        log("IMG", f"Descargando imagen para {orden_id} ({tipo}) con Selenium...")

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

        # Fallback: método original con requests
        log("IMG", "Usando fallback (requests)...")
        headers = {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
        }
        response = requests.get(img_url, headers=headers, timeout=15)

        if response.status_code != 200:
            log("WARN", f"Error descargando imagen: HTTP {response.status_code}")
            return ""

        img_base64 = base64.b64encode(response.content).decode('utf-8')
        content_type = response.headers.get('content-type', 'image/jpeg')
        ext = content_type.split('/')[-1].split(';')[0]
        if ext not in ['jpg', 'jpeg', 'png', 'gif', 'webp']:
            ext = 'jpg'

        filename = f"{orden_id}_{tipo}.{ext}"
        folder = "productos" if tipo == "producto" else "receipts"
        url = upload_to_supabase_storage(img_base64, filename, folder)

        log("IMG", f"OK Fallback: {url[:50]}...")
        return url

    except Exception as e:
        log("ERR-IMG", f"Error procesando imagen: {e}")
        return ""

# ==========================================
# ð" MATCH CON CATÃ"LOGO'''

if old_func in content:
    content = content.replace(old_func, new_func)
    print("   ✅ Función reemplazada!")
else:
    print("   ⚠️ No se encontró el patrón exacto, intentando búsqueda flexible...")
    # Buscar solo la firma de la función y agregar Selenium después
    if 'def descargar_y_subir_imagen(driver,' in content:
        # Solo agregar el bloque de Selenium al principio del try
        content = content.replace(
            'try:\n        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")',
            '''try:
        # ===== SELENIUM (NAVEGADOR REAL) =====
        try:
            log("IMG", "Selenium...")
            driver.get(img_url)
            time.sleep(3)
            imgs = driver.find_elements(By.XPATH, "//img")
            if imgs:
                b64 = imgs[0].screenshot_as_base64
                if b64:
                    fn = f"{orden_id}_{tipo}.png"
                    folder = "productos" if tipo == "producto" else "receipts"
                    url = upload_to_supabase_storage(b64, fn, folder)
                    if url:
                        log("IMG", f"OK Sel: {url[:40]}...")
                        return url
        except Exception as se:
            log("WARN", f"Selenium: {se}")
        # ===== END SELENIUM =====
        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")'''
        )
        print("   ✅ Selenium agregado al bloque try!")

# Guardar archivo modificado
with open('/tmp/scraper_modified.py', 'w', encoding='utf-8') as f:
    f.write(content)

# Copiar de vuelta al contenedor
print("3. Copiando archivo modificado al contenedor...")
result = subprocess.run(
    ['docker', 'cp', '/tmp/scraper_modified.py', 'ebay_stealth_bot:/app/ebay_stealth_scraper.py'],
    capture_output=True, text=True
)
print(f"   Result: {result.returncode}")
if result.stderr:
    print(f"   Stderr: {result.stderr}")

# Verificar
print("4. Verificando...")
result = subprocess.run(
    ['docker', 'exec', 'ebay_stealth_bot', 'grep', '-c', 'driver.get(img_url)', '/app/ebay_stealth_scraper.py'],
    capture_output=True, text=True
)
print(f"   driver.get count: {result.stdout.strip()}")

print("✅ Listo!")