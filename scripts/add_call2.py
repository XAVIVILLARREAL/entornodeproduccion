#!/usr/bin/env python3

with open("/app/ebay_playwright_scraper.py", "r") as f:
    content = f.read()

old_pattern = """        }

        # Verificar si ya existe
        res_check = supabase_select("compras_ebay2","""

new_pattern = """        }

        # Procesar imagen si existe
        foto_url = procesar_foto_recibo(compra, orden_id)
        if foto_url:
            compra["foto_recibo"] = foto_url
            log("IMG", "  Foto: OK")

        # Verificar si ya existe
        res_check = supabase_select("compras_ebay2","""

if old_pattern in content:
    content = content.replace(old_pattern, new_pattern)
    print("Added call to procesar_foto_recibo")
else:
    print("Pattern not found")

with open("/app/ebay_playwright_scraper.py", "w") as f:
    f.write(content)
print("Done")