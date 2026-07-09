$cmd = "docker cp scripts/replace_func.py ebay_stealth_bot:/tmp/replace_func.py && docker exec ebay_stealth_bot python3 /tmp/replace_func.py"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host $r.stdout