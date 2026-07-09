$cmd = "docker exec supabase-full-db-motor psql -U postgres -d postgres -c 'SELECT tablename FROM pg_tables WHERE scheman='public';'"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "=== TODAS LAS TABLAS ==="
Write-Host $r.stdout