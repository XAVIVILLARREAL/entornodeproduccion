# Listar bases de datos disponibles
$r = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20supabase-full-db-motor%20psql%20-U%20postgres%20-l' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout