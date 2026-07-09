$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20supabase-datos-chatwood-db-lite-1%20psql%20-U%20admin%20-d%20xtreme_db%20-t%20-c%20%22SELECT%20fecha%3A%3Avarchar%2C%20orden_id%2C%20producto%2C%20total_usd%2C%20foto_recibo%20FROM%20compras_ebay%20ORDER%20BY%20created_at%20DESC%20LIMIT%2010%3B%22'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Recent purchases:"
Write-Host $r.stdout