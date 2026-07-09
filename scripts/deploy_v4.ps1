$cmd = 'docker exec ebay_stealth_bot bash -c "mkdir -p /app/debug /app/logs && cp /app/ebay_stealth_scraper.py /app/ebay_stealth_scraper.py.bak"'
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Backup hecho"