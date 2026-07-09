$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20timeout%20120%20python3%20/app/ebay_playwright_scraper.py%20--once%202%3E%261'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 180
Write-Host "Playwright bot result:"
Write-Host $r.stdout