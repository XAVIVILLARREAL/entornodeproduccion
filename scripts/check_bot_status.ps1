# Verificar logs del bot
$r = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20logs%20ebay_stealth_bot%20--tail%2050' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "=== LOGS DEL BOT ==="
Write-Host $r.stdout