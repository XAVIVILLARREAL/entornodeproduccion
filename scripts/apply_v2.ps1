# Better injection script with cleaner pattern
$cmd = 'docker exec ebay_stealth_bot bash -c ''cat > /tmp/inj_v2.py << "INJEND"
#!/usr/bin/env python3
import re

with open("/app/ebay_playwright_scraper.py", "r") as f:
    content = f.read()

# Add the function
if "def procesar_foto_recibo" not in content:
    new_func = """
def procesar_foto_recibo(compra, orden_id):
    img_url = compra.get("foto_recibo", "")
    if not img_url or img_url == "Error Img":
        return None
    try:
        headers = {"User-Agent": "Mozilla/5.0", "Referer": "https://www.ebay.com/"}
        response = requests.get(img_url, headers=headers, timeout=30)
        if response.status_code == 200 and len(response.content) > 1000:
            filename = f"{orden_id}.jpg"
            upload_url = f"{SUPABASE_URL}/storage/v1/object/compras-ebay/{filename}"
            resp = requests.post(upload_url, headers={"apikey": SUPABASE_KEY, "Authorization": f"Bearer {SUPABASE_KEY}", "Content-Type": "image/jpeg", "x-upsert": "true"}, data=response.content)
            if resp.status_code in [200, 201]:
                return f"{SUPABASE_URL}/storage/v1/object/public/compras-ebay/{filename}"
            log("IMG", f"Upload failed: {resp.status_code}")
        else:
            log("IMG", f"Download failed: {response.status_code}")
    except Exception as e:
        log("IMG", f"Error img: {e}")
    return None

"""
    content = content.replace("def guardar_compra_en_supabase(compra):", new_func + "def guardar_compra_en_supabase(compra):")
    print("Added function")

# Modify guardar to process images - use exact line match
old_line = "            tiene_nexus = existente[0].get("
new_lines = """            foto_url = procesar_foto_recibo(compra, orden_id)
            if foto_url:
                compra["foto_recibo"] = foto_url
                log("IMG", "  Foto procesada")

            tiene_nexus = existente[0].get(""""

if old_line in content and "foto_url = procesar_foto_recibo" not in content:
    content = content.replace(old_line, new_lines, 1)
    print("Modified guardar")
else:
    print("Pattern already modified or not found")

with open("/app/ebay_playwright_scraper.py", "w") as f:
    f.write(content)
print("Done")
INJEND'''

$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Apply result:"
Write-Host $r.stdout