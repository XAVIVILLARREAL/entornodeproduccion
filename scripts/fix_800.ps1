# Corregir línea 800 - agregar driver antes de img_url
$cmd = "docker exec ebay_stealth_bot sed -i '800s/descargar_y_subir_imagen(/descargar_y_subir_imagen(driver, /' /app/ebay_stealth_scraper.py"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout

# Verificar
$v = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20sed%20-n%20%27800p%27%20/app/ebay_stealth_scraper.py' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Ahora:"
Write-Host $v.stdout