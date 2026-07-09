# Listar contenedores
$r = Invoke-RestMethod -Uri 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20ps%20--format%20%22table%20%7B%7B.Names%7D%7D%22' -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "=== CONTENEDORES ==="
Write-Host $r.stdout