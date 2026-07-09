$cmd = "docker cp scripts/fix_bot_v2.py ebay_stealth_bot:/tmp/fix_bot_v2.py && docker exec ebay_stealth_bot python3 /tmp/fix_bot_v2.py"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout