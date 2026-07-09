$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20supabase-datos-chatwood-db-lite-1%20psql%20-U%20admin%20-d%20xtreme_db%20-t%20-c%20%22SELECT%20count(*)%20as%20total%2C%20count(foto_recibo)%20as%20con_foto%2C%20count(enlace_item)%20as%20con_link%20FROM%20compras_ebay%3B%22'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Photos/Links status:"
Write-Host $r.stdout