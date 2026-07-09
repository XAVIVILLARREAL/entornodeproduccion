$cmd = "docker exec supabase-full-db-motor sh -c 'psql -U postgres -d postgres -t -c \"select column_name from information_schema.columns where table_name = '\''compras_ebay'\'' and column_name like '\''%imagen%'\'' or column_name like '\''%img%'\'' or column_name like '\''%foto%'\'' or column_name like '\''%image%'\'' or column_name like '\''%picture%'\'' or column_name like '\''%url%'\'' or column_name like '\''%picture%'\'';\"' 2>&1"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "=== COLUMNAS DE IMÁGENES ==="
Write-Host $r.stdout