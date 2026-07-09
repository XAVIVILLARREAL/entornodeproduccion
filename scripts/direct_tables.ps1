$cmd = "docker exec supabase-full-db-motor psql -U postgres -d postgres --tuples-only -c 'select table_name from information_schema.tables where table_schema = 'public';'"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout