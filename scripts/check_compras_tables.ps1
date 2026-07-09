$cmd = "docker exec supabase-full-db-motor psql -U postgres -d postgres -c 'SELECT table_name FROM information_schema.tables WHERE table_schema = 'public' AND table_name LIKE 'compras%';'"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "=== TABLAS COMPRAS ==="
Write-Host $r.stdout