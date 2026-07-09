$r = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20grep%20%27def%20descargar_y_subir_imagen%27%20/app/ebay_stealth_scraper.py' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "FUNCION:"
Write-Host $r.stdout
$r2 = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20grep%20%27SELENIUM%7Cselenium%7Cdriver%2C%27%20/app/ebay_stealth_scraper.py%20%7C%20head%20-5' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "SELENIUM:"
Write-Host $r2.stdout