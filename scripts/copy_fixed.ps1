$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20cp%20scripts/ebay_stealth_fixed.py%20ebay_stealth_bot:/app/ebay_stealth_scraper.py'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Copy result:"
Write-Host $r.stdout