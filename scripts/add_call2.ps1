# Add the call to procesar_foto_recibo
$cmd = 'docker exec ebay_stealth_bot bash -c ''cat > /tmp/add_call2.py << "CALL2END"
#!/usr/bin/env python3

with open("/app/ebay_playwright_scraper.py", "r") as f:
    content = f.read()

# The pattern is in the function that uses compras_ebay2
old_pattern = '        }

        # Verificar si ya existe
        res_check = supabase_select("compras_ebay2",'

new_pattern = '''        }

        # Procesar imagen si existe
        foto_url = procesar_foto_recibo(compra, orden_id)
        if foto_url:
            compra["foto_recibo"] = foto_url
            log("IMG", "  Foto: OK")

        # Verificar si ya existe
        res_check = supabase_select("compras_ebay2",'''

if old_pattern in content:
    content = content.replace(old_pattern, new_pattern)
    print("Added call to procesar_foto_recibo")
else:
    print("Pattern not found")

with open("/app/ebay_playwright_scraper.py", "w") as f:
    f.write(content)
print("Done")
CALL2END'''

$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Write:"
Write-Host $r.stdout