# Script simple para verificar MinIO
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== VERIFICANDO MINIO ===" -ForegroundColor Cyan

$cmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)

try {
    $response = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
    Write-Host "Response:" -ForegroundColor Yellow
    $response | ConvertTo-Json -Depth 5
} catch {
    Write-Host "Error: $_" -ForegroundColor Red
}