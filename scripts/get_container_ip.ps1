# Script para obtener IP del contenedor MinIO
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== OBTENER IP MINIO ===" -ForegroundColor Cyan

# Inspeccionar contenedor
$cmd = "docker inspect minio_storage --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}'"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host "Container IP: $($resp.stdout)"

# Obtener la gateway
$cmd2 = "docker inspect minio_storage --format '{{range .NetworkSettings.Networks}}{{.Gateway}}{{end}}'"
$encodedCmd2 = [System.Uri]::EscapeDataString($cmd2)
$resp2 = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd2" -Headers $headers -Method Get
Write-Host "Gateway: $($resp2.stdout)"

# Ver si el health check responde desde el contenedor
$cmd3 = "curl -s http://localhost:9000/minio/health/live"
$encodedCmd3 = [System.Uri]::EscapeDataString($cmd3)
$resp3 = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd3" -Headers $headers -Method Get
Write-Host "Health: $($resp3.stdout)"