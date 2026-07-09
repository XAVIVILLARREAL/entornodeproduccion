$cmd = 'docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | grep -i supabase'
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "=== CONTENEDORES SUPABASE ==="
Write-Host $r.stdout