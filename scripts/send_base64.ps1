$b64 = Get-Content -Path "c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/ebay_v4.b64" -Raw
$cmd = "echo '$b64' | tr -d '`' | base64 -d > /app/ebay_stealth_scraper.py"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Result: $($r | ConvertTo-Json -Compress)"