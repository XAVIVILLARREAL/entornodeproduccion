$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20supabase-datos-chatwood-db-lite-1%20psql%20-U%20admin%20-d%20xtreme_db%20-c%20%22SELECT%20imagen_url%20from%20compras_ebay%20where%20imagen_url%20is%20not%20null%20limit%205%3B%22'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Sample images:"
Write-Host $r.stdout