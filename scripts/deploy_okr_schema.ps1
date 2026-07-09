$cmd = "docker cp scripts/001_nexus_okr_schema.sql supabase-full-db-motor:/tmp/001_nexus_okr_schema.sql"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Copiado SQL"

$cmd2 = "docker exec supabase-full-db-motor sh -c 'cat /tmp/001_nexus_okr_schema.sql | psql -U postgres -d postgres'"
$uri2 = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd2)
$r2 = Invoke-RestMethod -Uri $uri2 -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r2.stdout