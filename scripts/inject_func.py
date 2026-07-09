#!/usr/bin/env python3
import sys

# The function to add
NEW_FUNC = '''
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
        log("IMG", f"Error img: {e}")
    return None


'''

# Read the file
try:
    with open('/app/ebay_playwright_scraper.py', 'r', encoding='utf-8') as f:
        content = f.read()
except:
    print("Error reading file")
    sys.exit(1)

# Check if function already exists
if 'def procesar_foto_recibo' in content:
    print("Function already exists")
else:
    # Add function before guardar_compra_en_supabase
    marker = "def guardar_compra_en_supabase(compra):"
    if marker in content:
        content = content.replace(marker, NEW_FUNC + marker)
        print("Added function")
    else:
        print("Marker not found!")
        sys.exit(1)

# Modify guardar_compra_en_supabase to call procesar_foto_recibo
# Find the existing check and add image processing
old_pattern = '''        if res_check.status_code == 200:
            existente = res_check.json()
            if existente and len(existente) > 0:
                tiene_nexus = existente[0].get('nexus_id') and existente[0].get('nexus_id') != ''
                log("DB", f"  Saltado (ya existe): {compra.get('producto', '')[:40]}...")
                return False

        payload'''

new_pattern = '''        if res_check.status_code == 200:
            existente = res_check.json()
            if existente and len(existente) > 0:
                tiene_nexus = existente[0].get('nexus_id') and existente[0].get('nexus_id') != ''
                log("DB", f"  Saltado (ya existe): {compra.get('producto', '')[:40]}...")
                return False

        # Procesar imagen ANTES de guardar
        foto_url = procesar_foto_recibo(compra, orden_id)
        if foto_url:
            compra['foto_recibo'] = foto_url
            log("IMG", f"  Foto: {foto_url[:50]}...")

        payload'''

if old_pattern in content:
    content = content.replace(old_pattern, new_pattern)
    print("Modified guardar_compra_en_supabase")
else:
    print("Pattern not found - trying partial match")
    # Try simpler pattern
    if "return False" in content and "Saltado" in content:
        print("Found partial match")

# Write back
try:
    with open('/app/ebay_playwright_scraper.py', 'w', encoding='utf-8') as f:
        f.write(content)
    print("File saved!")
except Exception as e:
    print(f"Error saving: {e}")
    sys.exit(1)

print("Done!")