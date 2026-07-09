# Script para reiniciar MinIO y verificar CORS
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "MINIO RESTART + CORS VERIFICATION" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# 1. Reiniciar MinIO
Write-Host "`n[1/4] Reiniciando MinIO..." -ForegroundColor Yellow
$restartUri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20restart%20minio_storage"
$restartResp = Invoke-RestMethod -Uri $restartUri -Headers $headers -Method Get
Write-Host "Restart: $($restartResp.stdout)"

# 2. Esperar a que MinIO esté disponible
Write-Host "`n[2/4] Esperando 15 segundos para que MinIO inicie..." -ForegroundColor Yellow
Start-Sleep -Seconds 15

# 3. Verificar CORS post-reinicio
Write-Host "`n[3/4] Verificando CORS post-reinicio..." -ForegroundColor Yellow
$corsCmd = [System.Uri]::EscapeDataString("docker exec minio_storage curl -s -I -X OPTIONS -H 'Origin: https://erp.xtremediagnostics.com' -H 'Access-Control-Request-Method: PUT' http://localhost:9000/cotizaciones-xtreme/test.txt")
$corsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$corsCmd" -Headers $headers -Method Get
Write-Host $corsResp.stdout

# 4. Verificar imágenes del dossier en MinIO
Write-Host "`n[4/4] Verificando imagenes del dossier..." -ForegroundColor Yellow
$folders = @("dossier", "IMAGENES_DOSSIER", "IMAGENES%20DOSSIER", "web-principal")
foreach ($folder in $folders) {
    $lsCmd = [System.Uri]::EscapeDataString("docker exec minio_storage mc ls local2/cotizaciones-xtreme/$folder/ 2>/dev/null")
    $lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$lsCmd" -Headers $headers -Method Get
    if ($lsResp.stdout) {
        Write-Host "`nCarpeta: $folder" -ForegroundColor Green
        Write-Host $lsResp.stdout
    }
}

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "DONE - Ahora prueba el envio desde el ERP" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan