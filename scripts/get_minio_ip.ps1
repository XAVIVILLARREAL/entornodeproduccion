# Script para obtener IP del contenedor MinIO
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== OBTENER IP MINIO ===" -ForegroundColor Cyan

# IP del contenedor
$cmd = "docker exec minio_storage hostname -I"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host "IP Container: $($resp.stdout)"

# Verificar si podemos acceder desde el host
$cmd2 = "curl -s -o /dev/null -w '%{http_code}' http://localhost:9000/minio/health/live"
$encodedCmd2 = [System.Uri]::EscapeDataString($cmd2)
$resp2 = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd2" -Headers $headers -Method Get
Write-Host "Health from container: $($resp2.stdout)"

# Puerto expuesto
$cmd3 = "docker port minio_storage"
$encodedCmd3 = [System.Uri]::EscapeDataString($cmd3)
$resp3 = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd3" -Headers $headers -Method Get
Write-Host "Ports: $($resp3.stdout)"

# Bridge network
$cmd4 = "docker network inspect bridge --format '{{range .IPAM.Config}}{{.Subnet}}{{end}}'"
$encodedCmd4 = [System.Uri]::EscapeDataString($cmd4)
$resp4 = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd4" -Headers $headers -Method Get
Write-Host "Bridge subnet: $($resp4.stdout)"