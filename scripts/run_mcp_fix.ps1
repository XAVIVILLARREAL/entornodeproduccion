$cmd = "docker cp scripts/mcp_copy_fix.sh ebay_stealth_bot:/tmp/mcp_copy_fix.sh && docker exec ebay_stealth_bot sh /tmp/mcp_copy_fix.sh 2>&1"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host $r.stdout