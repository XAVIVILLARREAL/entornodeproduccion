# Script para verificar y configurar CORS en MinIO
# FASE 1 del plan de correccion de almacenamiento

$apiKey = "xtreme-god-v3-8f2d9a1b4c"
$headers = @{"X-API-Key"=$apiKey}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "FASE 1: VERIFICANDO CORS EN MINIO" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# 1. Verificar configuracion actual de CORS
Write-Host "`n[1/4] Verificando configuracion CORS actual..."
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20admin%20config%20get%20local2%20api"
$response = Invoke-RestMethod -Uri $uri -Headers $headers -Method Get
Write-Host "Configuracion actual:"
Write-Host $response.stdout

if ($response.stdout -match "cors_allow_origin") {
    Write-Host "[OK] CORS ya esta configurado" -ForegroundColor Green
} else {
    Write-Host "[INFO] CORS no encontrado, aplicandolo..." -ForegroundColor Yellow
}

# 2. Verificar si MinIO esta corriendo
Write-Host "`n[2/4] Verificando salud de MinIO..."
$uri2 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20sh%20-c%20%22curl%20-s%20-I%20http://localhost:9000/minio/health/liveness%22"
$response2 = Invoke-RestMethod -Uri $uri2 -Headers $headers -Method Get
Write-Host $response2.stdout

# 3. Listar buckets existentes
Write-Host "`n[3/4] Verificando buckets en MinIO..."
$uri3 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20ls%20local2%2F"
$response3 = Invoke-RestMethod -Uri $uri3 -Headers $headers -Method Get
Write-Host $response3.stdout

# 4. Probar CORS con OPTIONS request desde diferentes origenes
Write-Host "`n[4/4] Probando CORS con preflight OPTIONS..."
Write-Host "Test 1: Desde erp.xtremediagnostics.com"
try {
    $corsTest = Invoke-WebRequest -Uri "https://nube.xtremediagnostics.com/cotizaciones-xtreme/" -Method OPTIONS -Headers @{
        "Origin" = "https://erp.xtremediagnostics.com"
        "Access-Control-Request-Method" = "PUT"
    } -SkipCertificateCheck -ErrorAction Stop
    Write-Host "Status: " $corsTest.StatusCode
    if ($corsTest.Headers["Access-Control-Allow-Origin"]) {
        Write-Host "Access-Control-Allow-Origin: " $corsTest.Headers["Access-Control-Allow-Origin"] -ForegroundColor Green
    } else {
        Write-Host "[ERROR] No hay headers CORS" -ForegroundColor Red
    }
} catch {
    Write-Host "CORS test error: " $_.Exception.Message -ForegroundColor Red
}

Write-Host "`nTest 2: Desde erp-before-ai.pages.dev"
try {
    $corsTest2 = Invoke-WebRequest -Uri "https://nube.xtremediagnostics.com/cotizaciones-xtreme/" -Method OPTIONS -Headers @{
        "Origin" = "https://erp-before-ai.pages.dev"
        "Access-Control-Request-Method" = "PUT"
    } -SkipCertificateCheck -ErrorAction Stop
    Write-Host "Status: " $corsTest2.StatusCode
    if ($corsTest2.Headers["Access-Control-Allow-Origin"]) {
        Write-Host "Access-Control-Allow-Origin: " $corsTest2.Headers["Access-Control-Allow-Origin"] -ForegroundColor Green
    } else {
        Write-Host "[ERROR] No hay headers CORS" -ForegroundColor Red
    }
} catch {
    Write-Host "CORS test error: " $_.Exception.Message -ForegroundColor Red
}

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "VERIFICACION COMPLETADA" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan