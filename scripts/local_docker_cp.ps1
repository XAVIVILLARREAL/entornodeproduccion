$cmd = "docker cp 'C:\Users\javir\vs-code-proyectos\ERP-BEFORE-AI\scripts\ebay_fixed_v4.py' ebay_stealth_bot:/app/ebay_stealth_scraper_v4.py"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Result: $($r | ConvertTo-Json)"