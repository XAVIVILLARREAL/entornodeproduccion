$content = Get-Content -Path 'scripts/ebay_stealth_scraper.py' -Raw
$encoded = [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($content))
$escaped = $encoded -replace '\+', '%2B' -replace '/', '%2F' -replace '=', '%3D'
$cmd = "echo '$encoded' | base64 -d > /app/ebay_stealth_scraper.py && echo SUCCESS"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 90
Write-Host $r.stdout