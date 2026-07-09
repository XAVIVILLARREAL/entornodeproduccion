# Script para verificar acceso a MinIO
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== VERIFICAR MINIO ===" -ForegroundColor Cyan

# Verificar API de MinIO
$cmd = "curl -s http://localhost:9000/"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host "API response: $($resp.stdout)"

# Ver logs de MinIO
$cmd2 = "docker logs minio_storage --tail 20 2>&1"
$encodedCmd2 = [System.Uri]::EscapeDataString($cmd2)
$resp2 = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd2" -Headers $headers -Method Get
Write-Host "Logs: $($resp2.stdout)"

# Verificar si MinIO tiene acceso de lectura a C:\
$cmd3 = "docker exec minio_storage mc ls local2/"
$encodedCmd3 = [System.Uri]::EscapeDataString($cmd3)
$resp3 = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd3" -Headers $headers -Method Get
Write-Host "MinIO buckets: $($resp3.stdout)"