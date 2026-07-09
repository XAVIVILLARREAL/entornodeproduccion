$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20grep%20-c%20%22procesar_foto_recibo%22%20/app/ebay_playwright_scraper.py'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Function occurrences:"
Write-Host $r.stdout