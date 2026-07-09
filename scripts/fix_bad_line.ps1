# Use git to restore the file from the repo
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20bash%20-c%20%22cd%20%2Fapp%20%26%26%20git%20checkout%20HEAD%20--%20ebay_playwright_scraper.py%20%7C%7C%20ls%20-la%22'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Git restore:"
Write-Host $r.stdout