$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20wc%20-l%20/app/ebay_stealth_scraper.py'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Lineas del archivo:"
Write-Host $r.stdout