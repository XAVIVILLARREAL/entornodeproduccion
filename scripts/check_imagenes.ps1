$cmd = 'docker exec supabase-full-db-motor psql -U postgres -d postgres -c "SELECT column_name FROM information_schema.columns WHERE table_name = '\''compras_ebay'\'' AND column_name LIKE '\''%img%'\'' OR column_name LIKE '\''%foto%'\'' OR column_name LIKE '\''%image%'\'' OR column_name LIKE '\''%pic%'\'';" 2>&1'
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "=== COLUMNAS DE IMÁGENES ==="
Write-Host $r.stdout