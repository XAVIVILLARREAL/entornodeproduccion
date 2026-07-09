$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "CORRECTION CORS GLOBAL EN MINIO" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# El problema: MINIO_API_CORS_ALLOW_ORIGIN esta configurado como https://www.xtremediagnostics.com
# Pero el ERP esta en erp.xtremediagnostics.com
# Vamos a cambiarlo a * para permitir todos los origines

Write-Host "`n[1/3] Cambiando CORS global a * (permitir todos los origenes)..."
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20admin%20config%20set%20local2%20api%20cors_allow_origin%3D%2A"
$response = Invoke-RestMethod -Uri $uri -Headers $headers -Method Get
Write-Host "Resultado config set: $($response.stdout) $($response.stderr)"

# Reiniciar el contenedor para aplicar cambios
Write-Host "`n[2/3] Reiniciando MinIO para aplicar CORS..."
$uri2 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20restart%20minio_storage"
$response2 = Invoke-RestMethod -Uri $uri2 -Headers $headers -Method Get
Write-Host "Reinicio: $($response2.stdout)"

# Esperar a que MinIO este disponible
Start-Sleep -Seconds 5

# Verificar que esta corriendo
Write-Host "`n[3/3] Verificando configuracion CORS..."
$uri3 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20admin%20config%20get%20local2%20api"
$response3 = Invoke-RestMethod -Uri $uri3 -Headers $headers -Method Get
Write-Host "Configuracion actual: $($response3.stdout)"

Write-Host "`n========================================" -ForegroundColor Green
Write-Host "CORS GLOBAL ACTUALIZADO" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host "Ahora cors_allow_origin=* deberia permitir requests de cualquier origen"
Write-Host "Prueba el envio de cotizacion de nuevo"
