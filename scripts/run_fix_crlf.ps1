$cmd = "docker cp scripts/fix_crlf.py ebay_stealth_bot:/tmp/fix_crlf.py && docker exec ebay_stealth_bot python3 /tmp/fix_crlf.py 2>&1"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host $r.stdout