$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20sed%20-i%20%27196d%27%20/app/ebay_stealth_scraper.py'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Del line 196:"
Write-Host $r.stdout
Write-Host "---"
$uri2 = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20sed%20-i%20%27198d%27%20/app/ebay_stealth_scraper.py'
$r2 = Invoke-RestMethod -Uri $uri2 -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Del line 198:"
Write-Host $r2.stdout