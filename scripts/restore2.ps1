# Restore and try a different approach - use sed to insert a single line
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20cp%20/app/ebay_stealth_scraper.py.bak%20/app/ebay_playwright_scraper.py'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Restore:"
Write-Host $r.stdout