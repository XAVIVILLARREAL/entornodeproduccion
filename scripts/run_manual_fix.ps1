$cmd = "docker cp scripts/manual_fix.sh ebay_stealth_bot:/tmp/manual_fix.sh && docker exec ebay_stealth_bot sh /tmp/manual_fix.sh"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout