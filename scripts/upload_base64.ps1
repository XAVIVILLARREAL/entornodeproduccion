$content = Get-Content -Path "c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/ebay_fixed_v4.py" -Raw -Encoding UTF8
$bytes = [System.Text.Encoding]::UTF8.GetBytes($content)
$base64 = [Convert]::ToBase64String($bytes)
$cmd = "echo '$base64' | base64 -d > /app/ebay_stealth_scraper.py"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Upload: $($r.stdout)"