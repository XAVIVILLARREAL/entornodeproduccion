# Ver schemas
$r = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20supabase-full-db-motor%20psql%20-U%20postgres%20-d%20xtreme_db%20-c%20%22SELECT%20schema_name%20FROM%20information_schema.schemata%3B%22' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout