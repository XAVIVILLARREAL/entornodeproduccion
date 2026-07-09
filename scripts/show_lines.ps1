$r = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20sed%20-n%20%27594p%27%20/app/ebay_stealth_scraper.py' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Linea 594:"
Write-Host $r.stdout
$hex = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20sed%20-n%20%27594p%27%20/app/ebay_stealth_scraper.py%20%7C%20xxd%20%7C%20head%20-3' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Hex:"
Write-Host $hex.stdout