$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20grep%20-n%20%22Saltado%20ya%20existe%22%20/app/ebay_playwright_scraper.py'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Check line:"
Write-Host $r.stdout