$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20grep%20-n%20%22foto_recibo%7CFOTO%7Cdownload%22%20/app/ebay_playwright_scraper.py%20%7C%20head%20-20'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Foto code:"
Write-Host $r.stdout