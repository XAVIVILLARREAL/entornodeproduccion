# Ver qué base de datos usa el bot
$r = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20grep%20-i%20%22supabase%7Cdatabase%7Cpostgres%22%20/app/ebay_stealth_scraper.py%20%7C%20head%20-5' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout