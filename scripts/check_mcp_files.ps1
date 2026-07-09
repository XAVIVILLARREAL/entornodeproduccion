# Script para verificar capacidades del MCP server
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== VERIFICAR CAPACIDADES MCP ===" -ForegroundColor Cyan

# Ver los endpoints disponibles del MCP
$cmd = "help 2>&1 || echo 'No help'"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/" -Headers $headers -Method Get
Write-Host "MCP Root: $($resp | ConvertTo-Json)"

# Verificar si hay endpoint de upload
$cmd2 = "ls /app/ 2>&1 || ls /"
$encodedCmd2 = [System.Uri]::EscapeDataString($cmd2)
$resp2 = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd2" -Headers $headers -Method Get
Write-Host "App structure: $($resp2.stdout)"

# Verificar los métodos disponibles
Write-Host "`nVerificando POST endpoint:" -ForegroundColor Yellow
$testBody = @{"cmd"="echo test"} | ConvertTo-Json
$testResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec" -Headers $headers -Method Post -Body $testBody -ContentType "application/json"
Write-Host "POST test: $($testResp | ConvertTo-Json)"