$cmd = "docker cp scripts/complete_fixed_bot.py ebay_stealth_bot:/tmp/complete_fixed_bot.py && docker exec ebay_stealth_bot python3 /tmp/complete_fixed_bot.py"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout