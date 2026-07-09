$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20supabase-full-db-motor%20psql%20-U%20postgres%20-d%20postgres%20-t%20-c%20%22SELECT%20count(*)%2C%20COUNT(CASE%20when%20imagen_url%20is%20not%20null%20then%201%20end)%20FROM%20compras_ebay%3B%22'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Compras eBay data:"
Write-Host $r.stdout