$cmd = "docker exec ebay_stealth_bot sed -i 's/def descargar_y_subir_imagen(img_url,/def descargar_y_subir_imagen(driver, img_url,/' /app/ebay_stealth_scraper.py"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Sed executed:"
Write-Host $r.stdout
$verify = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20grep%20%27def%20descargar_y_subir_imagen%27%20/app/ebay_stealth_scraper.py' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Verification:"
Write-Host $verify.stdout