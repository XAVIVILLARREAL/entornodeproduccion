#!/usr/bin/env python3

with open("/app/ebay_playwright_scraper.py", "r") as f:
    content = f.read()

# Add the call before "guardar_compra_en_supabase"
old_pattern = '        if res_check.status_code == 200:\n            existente = res_check.json()\n            if existente and len(existente) > 0:\n                log("DB", f"  Saltado'

new_pattern = '''        foto_url = procesar_foto_recibo(compra, orden_id)
        if foto_url:
            compra["foto_recibo"] = foto_url
            log("IMG", f"  Foto: {foto_url[:50]}...")

        if res_check.status_code == 200:
            existente = res_check.json()
            if existente and len(existente) > 0:
                log("DB", f"  Saltado'''

if old_pattern in content:
    content = content.replace(old_pattern, new_pattern)
    print("Added call to procesar_foto_recibo")
else:
    print("Pattern not found")

with open("/app/ebay_playwright_scraper.py", "w") as f:
    f.write(content)
print("Done")