# Use sed to insert lines after a specific pattern
$cmd = 'docker exec ebay_stealth_bot bash -c ''cat > /tmp/sed_add.sh << "SEDEND"
#!/bin/bash

# Create the lines to insert
cat > /tmp/new_lines.txt << "LINESEND"
        # Procesar imagen si existe
        foto_url = procesar_foto_recibo(compra, orden_id)
        if foto_url:
            compra["foto_recibo"] = foto_url
            log("IMG", "  Foto: OK")

LINESEND

# Use sed to insert after the pattern
sed -i "/^        }$/r /tmp/new_lines.txt" /app/ebay_playwright_scraper.py

echo "Done"
SEDEND'''

$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Result:"
Write-Host $r.stdout