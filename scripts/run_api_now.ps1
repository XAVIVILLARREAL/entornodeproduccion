$cmd = 'docker exec ebay_stealth_bot timeout 60 python3 /app/ebay_api_scraper.py --once 2>&1'
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 90
Write-Host "=== EBAY API SCRAPER RUN ==="
Write-Host $r.stdout