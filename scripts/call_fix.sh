#!/bin/bash
# Script para modificar el bot usando sed/awk

# Primero, crear un backup
cp /app/ebay_stealth_scraper.py /app/ebay_stealth_scraper.py.bak

# Buscar la línea donde está la función original y su fin
# La función empieza en la línea 594 aproximadamente
# Necesitamos:
# 1. Comentar la función original
# 2. Agregar la nueva función antes
# 3. Modificar la llamada para incluir el driver

# Buscar la función original (líneas 594-631 aproximadamente)
# Reemplazar con sed
sed -i 's/def descargar_y_subir_imagen(img_url, orden_id, tipo="producto"):/def descargar_y_subir_imagen(driver, img_url, orden_id, tipo="producto"):/' /app/ebay_stealth_scraper.py

# Agregar el parámetro driver a la llamada
sed -i "s/descargar_y_subir_imagen(\s*compra\['imagen_producto_url'\],\s*compra.get('orden_id', ''))/descargar_y_subir_imagen(driver, compra['imagen_producto_url'], compra.get('orden_id', ''))/g" /app/ebay_stealth_scraper.py

# Agregar la función fallback después de la función principal
cat >> /app/ebay_stealth_scraper.py << 'EOFALLBACK'

# ==========================================
# FALLBACK: Método alternativo si Selenium falla
# ==========================================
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
EOFALLBACK

echo "✅ Bot modificado exitosamente!"