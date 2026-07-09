$content = 'print("test v4 OK")'
$cmd = "docker exec ebay_stealth_bot bash -c 'echo \"$content\" > /app/test_v4.py'"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout