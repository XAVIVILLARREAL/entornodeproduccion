# Fix the syntax error - restore the original file first
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20cp%20/app/ebay_playwright_scraper.py.bak%20/app/ebay_playwright_scraper.py%202%3E%261%20%7C%7C%20docker%20exec%20ebay_stealth_bot%20ls%20/app/ebay_playwright_scraper.py*'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Restore:"
Write-Host $r.stdout