# Add the call to procesar_foto_recibo in guardar_compra_en_supabase
$cmd = 'docker exec ebay_stealth_bot bash -c ''cat > /tmp/add_call.py << "CALLEND"
#!/usr/bin/env python3

with open("/app/ebay_playwright_scraper.py", "r") as f:
    content = f.read()

# Add the call before "guardar_compra_en_supabase"
# Find the pattern where we check if order exists and add the image processing
old_pattern = '''        if res_check.status_code == 200:
            existente = res_check.json()
            if existente and len(existente) > 0:
                log("DB", f"  Saltado'''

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
    print("Pattern not found - trying alternative")
    # Try alternative pattern
    alt_pattern = "res_check = supabase_select"
    if alt_pattern in content:
        print("Found alternative pattern")

with open("/app/ebay_playwright_scraper.py", "w") as f:
    f.write(content)
print("Done")
CALLEND'''

$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Result:"
Write-Host $r.stdout