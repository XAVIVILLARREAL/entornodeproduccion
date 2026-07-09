$cmd = "docker cp scripts/check_cols.py supabase-full-db-motor:/tmp/check_cols.py && docker exec supabase-full-db-motor python3 /tmp/check_cols.py 2>&1"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout