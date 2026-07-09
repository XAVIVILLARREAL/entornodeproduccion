$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20supabase-datos-chatwood-db-lite-1%20psql%20-U%20admin%20-d%20xtreme_db%20-t%20-c%20%22SELECT%20count(*)%20as%20total%2C%20count(imagen_url)%20as%20con_foto%2C%20count(CASE%20when%20imagen_url%20like%20%27%25supabase%25%27%20then%201%20end)%20as%20en_storage%20FROM%20compras_ebay%3B%22'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Photos status:"
Write-Host $r.stdout