$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20tail%20-50%20/app/logs/ebay_playwright.log%202>/dev/null%20%7C%7C%20tail%20-30%20/app/logs/ebay_stealth.log'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Recent log:"
Write-Host $r.stdout