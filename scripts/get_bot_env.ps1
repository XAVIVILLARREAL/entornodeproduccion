# Ver variables de entorno del bot
$r = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20env%20%7C%20grep%20-i%20supabase' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout