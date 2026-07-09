# Verificar archivo copiado via MCP
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== VERIFICAR ARCHIVO ===" -ForegroundColor Cyan

$cmd = "docker exec minio_storage ls -la /tmp/logo-sin-fondo.png"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host "Archivo: $($resp.stdout)"

# Si tiene 0 bytes, probar de nuevo con docker cp desde MCP
if ($resp.stdout -match "0$" -or $resp.stdout -match "0B") {
    Write-Host "Archivo vacio, reintentando..." -ForegroundColor Yellow
    
    # Copiar de nuevo
    $cpCmd = "docker cp `"C:\tmp\filedn_images\logo-sin-fondo.png`" minio_storage:/tmp/logo-sin-fondo.png"
    $encodedCpCmd = [System.Uri]::EscapeDataString($cpCmd)
    $cpResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCpCmd" -Headers $headers -Method Get
    Write-Host "cp result: $($cpResp.code)"
    
    # Verificar de nuevo
    $cmd2 = "docker exec minio_storage ls -la /tmp/logo-sin-fondo.png"
    $encodedCmd2 = [System.Uri]::EscapeDataString($cmd2)
    $resp2 = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd2" -Headers $headers -Method Get
    Write-Host "Archivo despues de retry: $($resp2.stdout)"
}

# Subir a MinIO
Write-Host "Subiendo a MinIO:" -ForegroundColor Yellow
$mcCmd = "docker exec minio_storage mc cp /tmp/logo-sin-fondo.png local2/cotizaciones-xtreme/dossier/logo-sin-fondo.png 2>&1"
$encodedMcCmd = [System.Uri]::EscapeDataString($mcCmd)
$mcResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedMcCmd" -Headers $headers -Method Get
Write-Host "mc result: $($mcResp.stdout)"