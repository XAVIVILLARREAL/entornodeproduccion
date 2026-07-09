$cmd = "docker exec ebay_stealth_bot sed -i 's/descargar_y_subir_imagen(\s*compra/descargar_y_subir_imagen(driver, compra/g' /app/ebay_stealth_scraper.py"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Calls updated:"
Write-Host $r.stdout

# Verificar cuántas llamadas hay ahora
$count = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20grep%20-c%20%27descargar_y_subir_imagen(driver,%27%20/app/ebay_stealth_scraper.py' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Llamadas con driver:"
Write-Host $count.stdout