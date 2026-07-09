$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20supabase-datos-chatwood-db-lite-1%20psql%20-U%20admin%20-d%20xtreme_db%20-t%20-c%20%22SELECT%20column_name%20FROM%20information_schema.columns%20WHERE%20table_name%20%3D%20%27compras_ebay%27%3B%22'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Columns:"
Write-Host $r.stdout