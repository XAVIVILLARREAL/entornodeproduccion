$cmd = 'docker exec ebay_stealth_bot cat /app/ebay_stealth_scraper.py 2>&1 | head -200'
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "=== SCRAPER PRIMERAS 200 LÍNEAS ==="
Write-Host $r.stdout