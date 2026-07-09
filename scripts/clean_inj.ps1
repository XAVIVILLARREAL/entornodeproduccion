# Simpler approach - write a small Python file that does the modification
$cmd = 'docker exec ebay_stealth_bot bash -c ''cat > /tmp/clean_inj.py << "CLEANEND"
#!/usr/bin/env python3
import os

target = "/app/ebay_playwright_scraper.py"

# Read original
with open(target, "r") as f:
    lines = f.readlines()

# Find the line to insert before
new_lines = []
for i, line in enumerate(lines):
    new_lines.append(line)
    if line.strip().startswith("def guardar_compra_en_supabase(compra):"):
        # Add our function before this line
        func = """
def procesar_foto_recibo(compra, orden_id):
    img_url = compra.get("foto_recibo", "")
    if not img_url or img_url == "Error Img":
        return None
    try:
        headers = {"User-Agent": "Mozilla/5.0"}
        response = requests.get(img_url, headers=headers, timeout=30)
        if response.status_code == 200 and len(response.content) > 1000:
            filename = f"{orden_id}.jpg"
            upload_url = f"{SUPABASE_URL}/storage/v1/object/compras-ebay/{filename}"
            resp = requests.post(upload_url, headers={"apikey": SUPABASE_KEY, "Authorization": f"Bearer {SUPABASE_KEY}", "Content-Type": "image/jpeg", "x-upsert": "true"}, data=response.content)
            if resp.status_code in [200, 201]:
                return f"{SUPABASE_URL}/storage/v1/object/public/compras-ebay/{filename}"
    except:
        pass
    return None

"""
        new_lines.append(func)
        print("Added function")

# Write back
with open(target, "w") as f:
    f.writelines(new_lines)

print("Done")
CLEANEND'''

$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Result:"
Write-Host $r.stdout