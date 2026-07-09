$cmd = "docker cp scripts/new_bot_fixed.py ebay_stealth_bot:/tmp/new_bot_fixed.py && docker exec ebay_stealth_bot python3 /tmp/new_bot_fixed.py 2>&1"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host $r.stdout