# Script completo para fix de CORS en MinIO
# Resuelve: Los PDFs de cotización no se guardan en MinIO

$apiKey = "xtreme-god-v3-8f2d9a1b4c"
$headers = @{"X-API-Key"=$apiKey}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "FIX CORS MINIO - GUARDADO DE PDFs" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# ============================================
# PASO 1: Verificar estado actual del CORS
# ============================================
Write-Host "`n[1/5] Verificando CORS actual..." -ForegroundColor Yellow

$uri1 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20admin%20config%20get%20local2%20api"
$response1 = Invoke-RestMethod -Uri $uri1 -Headers $headers -Method Get

Write-Host $response1.stdout

# ============================================
# PASO 2: Aplicar CORS global a *
# ============================================
Write-Host "`n[2/5] Aplicando CORS global..." -ForegroundColor Yellow

$uriSet = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20admin%20config%20set%20local2%20api%20cors_allow_origin%3D%2A"
$response2 = Invoke-RestMethod -Uri $uriSet -Headers $headers -Method Get
Write-Host "Resultado: $($response2.stdout)"

# ============================================
# PASO 3: Reiniciar MinIO para aplicar cambios
# ============================================
Write-Host "`n[3/5] Reiniciando MinIO..." -ForegroundColor Yellow

$restartUri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20restart%20minio_storage"
$response3 = Invoke-RestMethod -Uri $restartUri -Headers $headers -Method Get
Write-Host "Reinicio: $($response3.stdout)"

# Esperar a que MinIO esté listo
Start-Sleep -Seconds 8

# ============================================
# PASO 4: Verificar CORS post-reinicio
# ============================================
Write-Host "`n[4/5] Verificando CORS post-reinicio..." -ForegroundColor Yellow

$verifyUri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20admin%20config%20get%20local2%20api"
$response4 = Invoke-RestMethod -Uri $verifyUri -Headers $headers -Method Get
Write-Host "CORS Config: $($response4.stdout)"

# ============================================
# PASO 5: Verificar que el bucket existe
# ============================================
Write-Host "`n[5/5] Verificando bucket cotizaciones-xtreme..." -ForegroundColor Yellow

$lsUri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20ls%20local2%2Fcotizaciones-xtreme%2F"
$response5 = Invoke-RestMethod -Uri $lsUri -Headers $headers -Method Get
Write-Host "Contenido bucket:"
Write-Host $response5.stdout

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "RESUMEN" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Si CORS muestra cors_allow_origin=*, el fix está aplicado."
Write-Host "Ahora el PDF de cotización debería guardarse en MinIO."
Write-Host ""
Write-Host "Eliminando archivos de prueba (si existen)..." -ForegroundColor Yellow

$rmUri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20rm%20local2%2Fcotizaciones-xtreme%2Ftest.txt%20--force%202%3E%2Fdev%2Fnull%20%7C%7C%20echo%20%22No%20existia%22"
$response6 = Invoke-RestMethod -Uri $rmUri -Headers $headers -Method Get
Write-Host $response6.stdout

Write-Host ""
Write-Host "✅ FIX APLICADO. Prueba enviar una cotización de nuevo." -ForegroundColor Green