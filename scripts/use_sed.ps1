# Use sed to inject - safer approach
$cmd = 'docker exec ebay_stealth_bot bash -c ''cat > /tmp/inj_sed.sh << "SEDEND"
#!/bin/bash

# Create the function file
cat > /tmp/new_func.py << "FUNCEND"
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

FUNCEND

echo "Function file created"
SEDEND'''

$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Result:"
Write-Host $r.stdout