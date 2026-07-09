# Simplest approach - prepend the function to the file
$cmd = 'docker exec ebay_stealth_bot bash -c ''cat > /tmp/prepend_func.py << "PREPENDEND"
#!/usr/bin/env python3
func = """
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
    except:
        pass
    return None

"""
with open("/app/ebay_playwright_scraper.py", "r") as f:
    content = f.read()
if "def procesar_foto_recibo" not in content:
    with open("/app/ebay_playwright_scraper.py", "w") as f:
        f.write(func + content)
    print("Prepended function")
else:
    print("Function exists")
PREPENDEND'''

$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Result:"
Write-Host $r.stdout