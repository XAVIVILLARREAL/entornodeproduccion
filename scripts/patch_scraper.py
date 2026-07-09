#!/usr/bin/env python3
import re

# Read the file
with open('/app/ebay_playwright_scraper.py', 'r', encoding='utf-8') as f:
    content = f.read()

# New functions to add
new_functions = '''
def procesar_foto_recibo(compra, orden_id):
    """Descarga foto de eBay y sube a Supabase Storage"""
    img_url = compra.get('foto_recibo', '')
    if not img_url or img_url == 'Error Img':
        return None
    
    try:
        headers = {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
            'Accept': 'image/webp,image/apng,image/*,*/*;q=0.8',
            'Referer': 'https://www.ebay.com/'
        }
        response = requests.get(img_url, headers=headers, timeout=30)
        
        if response.status_code == 200 and len(response.content) > 1000:
            filename = f"{orden_id}.jpg"
            upload_url = f"{SUPABASE_URL}/storage/v1/object/compras-ebay/{filename}"
            
            resp = requests.post(upload_url, headers={
                "apikey": SUPABASE_KEY,
                "Authorization": f"Bearer {SUPABASE_KEY}",
                "Content-Type": "image/jpeg",
                "x-upsert": "true"
            }, data=response.content)
            
            if resp.status_code in [200, 201]:
                return f"{SUPABASE_URL}/storage/v1/object/public/compras-ebay/{filename}"
            else:
                log("IMG", f"Upload failed: {resp.status_code}")
        else:
            log("IMG", f"Download failed: {response.status_code}")
    except Exception as e:
        log("IMG", f"Error processing img: {e}")
    
    return None


'''

# Find guardar_compra_en_supabase and add new function before it
old_guardar = "def guardar_compra_en_supabase(compra):"
if old_guardar in content:
    content = content.replace(old_guardar, new_functions + old_guardar)
    print("Added procesar_foto_recibo function")
else:
    print("Function not found!")

# Modify guardar_compra_en_supabase to process images
# Find the check for existente and add image processing after it
old_check = '''        if res_check.status_code == 200:
            existente = res_check.json()
            if existente and len(existente) > 0:
                tiene_nexus = existente[0].get('nexus_id') and existente[0].get('nexus_id') != ''
                log("DB", f"  Saltado (ya existe): {compra.get('producto', '')[:40]}... [nexus_id={'✅' if tiene_nexus else '❌'}]")
                return False

        payload'''

new_check = '''        if res_check.status_code == 200:
            existente = res_check.json()
            if existente and len(existente) > 0:
                tiene_nexus = existente[0].get('nexus_id') and existente[0].get('nexus_id') != ''
                log("DB", f"  Saltado (ya existe): {compra.get('producto', '')[:40]}... [nexus_id={'OK' if tiene_nexus else 'NO'}]")
                return False

        # Procesar imagen ANTES de guardar
        foto_url = procesar_foto_recibo(compra, orden_id)
        if foto_url:
            compra['foto_recibo'] = foto_url
            log("IMG", f"  Foto procesada: {foto_url[:60]}...")

        payload'''

content = content.replace(old_check, new_check)
print("Modified guardar_compra_en_supabase")

# Write back
with open('/app/ebay_playwright_scraper.py', 'w', encoding='utf-8') as f:
    f.write(content)

print("Done!")