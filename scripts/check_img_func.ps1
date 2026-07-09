$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20grep%20-n%20%22Error%20Img%7Cdescargar%7Csubir%7Cimagen%22%20/app/ebay_playwright_scraper.py%20%7C%20head%20-30'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Image function:"
Write-Host $r.stdout