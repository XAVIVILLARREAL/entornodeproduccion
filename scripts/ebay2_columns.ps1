# Ver columnas de compras_ebay2
$r = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20supabase-full-db-motor%20psql%20-U%20postgres%20-d%20postgres%20-t%20-c%20%22SELECT%20column_name%20FROM%20information_schema.columns%20WHERE%20table_name%20%3D%20%27compras_ebay2%27%20ORDER%20BY%20ordinal_position%3B%22' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "=== COLUMNAS DE compras_ebay2 ==="
Write-Host $r.stdout