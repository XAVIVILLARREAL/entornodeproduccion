$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20ls%20/ms-playwright/chromium-1217/chrome-linux64/ 2>/dev/null || docker exec ebay_stealth_bot ls /root/.cache/ms-playwright/chromium*/chrome-linux/ 2>/dev/null || echo "Not found"'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Playwright chromium:"
Write-Host $r.stdout