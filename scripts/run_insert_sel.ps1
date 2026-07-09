$cmd = "docker cp scripts/insert_sel.sh ebay_stealth_bot:/tmp/insert_sel.sh && docker exec ebay_stealth_bot sh /tmp/insert_sel.sh 2>&1"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host $r.stdout