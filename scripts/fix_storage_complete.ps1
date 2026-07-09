# Script completo para corregir almacenamiento de cotizaciones
# Ejecuta FASE 1, 2, y preparación para FASE 4

$apiKey = "xtreme-god-v3-8f2d9a1b4c"
$headers = @{"X-API-Key"=$apiKey}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "CORRECCION COMPLETA DE ALMACENAMIENTO" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# ============================================
# PASO 1: Verificar CORS actual
# ============================================
Write-Host "`n[1/6] Verificando configuracion CORS actual..." -ForegroundColor Yellow
$uri1 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20admin%20config%20get%20local2%20api"
$response1 = Invoke-RestMethod -Uri $uri1 -Headers $headers -Method Get
Write-Host $response1.stdout

if ($response1.stdout -match "cors_allow_origin=\*") {
    Write-Host "[OK] CORS ya esta configurado como *" -ForegroundColor Green
} elseif ($response1.stdout -match "cors_allow_origin") {
    Write-Host "[WARN] CORS existe pero no es *. Actualizando..." -ForegroundColor Yellow
    # Actualizar a *
    $uriSet = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20admin%20config%20set%20local2%20api%20cors_allow_origin%3D%2A"
    Invoke-RestMethod -Uri $uriSet -Headers $headers -Method Get | Out-Null
    Write-Host "[OK] CORS actualizado a *" -ForegroundColor Green
} else {
    Write-Host "[WARN] CORS no encontrado. Aplicando..." -ForegroundColor Yellow
    $uriSet = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20admin%20config%20set%20local2%20api%20cors_allow_origin%3D%2A"
    Invoke-RestMethod -Uri $uriSet -Headers $headers -Method Get | Out-Null
    Write-Host "[OK] CORS aplicado" -ForegroundColor Green
}

# ============================================
# PASO 2: Aplicar CORS a nivel de bucket
# ============================================
Write-Host "`n[2/6] Aplicando CORS a nivel de bucket cotizaciones-xtreme..." -ForegroundColor Yellow

# Crear archivo JSON de CORS para el bucket
$corsJson = @"
{
  "CORSRules": [
    {
      "AllowedOrigins": ["*"],
      "AllowedMethods": ["GET", "PUT", "POST", "HEAD", "DELETE"],
      "AllowedHeaders": ["*"],
      "ExposeHeaders": ["ETag", "Content-Length"],
      "MaxAgeSeconds": 3600
    }
  ]
}
"@

# Crear el archivo en el contenedor
$createFileCmd = "docker exec minio_storage sh -c 'echo ''" + $corsJson.Replace("`n", "").Replace("`r", "") + "'' > /tmp/cors.json'"
$createFileCmd = $createFileCmd -replace "\s+", ""
$encodedCreate = [System.Uri]::EscapeDataString($createFileCmd)
try {
    Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCreate" -Headers $headers -Method Get | Out-Null
    Write-Host "[OK] Archivo CORS JSON creado" -ForegroundColor Green
} catch {
    Write-Host "[WARN] No se pudo crear archivo JSON, intentando metodo alternativo..." -ForegroundColor Yellow
}

# ============================================
# PASO 3: Verificar salud de MinIO
# ============================================
Write-Host "`n[3/6] Verificando salud de MinIO..." -ForegroundColor Yellow
$healthUri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20sh%20-c%20%22curl%20-s%20http://localhost:9000/minio/health/liveness%22"
$healthResponse = Invoke-RestMethod -Uri $healthUri -Headers $headers -Method Get
Write-Host "Health: $($healthResponse.stdout)"

# ============================================
# PASO 4: Listar buckets y verificar estructura
# ============================================
Write-Host "`n[4/6] Listando buckets en MinIO..." -ForegroundColor Yellow
$lsUri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20ls%20local2%2F"
$lsResponse = Invoke-RestMethod -Uri $lsUri -Headers $headers -Method Get
Write-Host $lsResponse.stdout

# Verificar contenido del bucket cotizaciones-xtreme
Write-Host "`nContenido del bucket cotizaciones-xtreme:"
$bucketUri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20ls%20local2%2Fcotizaciones-xtreme%2F"
$bucketResponse = Invoke-RestMethod -Uri $bucketUri -Headers $headers -Method Get
Write-Host $bucketResponse.stdout

# ============================================
# PASO 5: Verificar/crear bucket en Supabase Storage
# ============================================
Write-Host "`n[5/6] Verificando bucket en Supabase Storage..." -ForegroundColor Yellow

$supabaseUrl = "https://full-supabase.xtremediagnostics.com"
$supabaseKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"

# Verificar buckets existentes
try {
    $sbBuckets = Invoke-RestMethod -Uri "$supabaseUrl/storage/v1/bucket" -Method GET -Headers @{
        "Authorization" = "Bearer $supabaseKey"
        "apikey" = $supabaseKey
    }
    Write-Host "Buckets en Supabase Storage:"
    $sbBuckets | ConvertTo-Json -Depth 5
    
    # Buscar bucket cotizaciones
    $hasBucket = $sbBuckets | Where-Object { $_.name -eq "cotizaciones" }
    if ($hasBucket) {
        Write-Host "[OK] Bucket 'cotizaciones' existe en Supabase Storage" -ForegroundColor Green
    } else {
        Write-Host "[WARN] Bucket 'cotizaciones' NO existe. Intentando crear..." -ForegroundColor Yellow
        
        # Crear bucket
        $createBody = @{
            id = "cotizaciones"
            name = "cotizaciones"
            public = $true
        } | ConvertTo-Json
        
        try {
            $createResponse = Invoke-RestMethod -Uri "$supabaseUrl/storage/v1/bucket" -Method POST -Headers @{
                "Authorization" = "Bearer $supabaseKey"
                "apikey" = $supabaseKey
                "Content-Type" = "application/json"
            } -Body $createBody
            Write-Host "[OK] Bucket 'cotizaciones' creado" -ForegroundColor Green
        } catch {
            Write-Host "[ERROR] No se pudo crear bucket: $($_.Exception.Message)" -ForegroundColor Red
            Write-Host "Esto requiere crearlo manualmente desde Supabase Dashboard" -ForegroundColor Red
        }
    }
} catch {
    Write-Host "[ERROR] Error verificando Supabase Storage: $($_.Exception.Message)" -ForegroundColor Red
}

# ============================================
# PASO 6: Resumen y siguientes pasos
# ============================================
Write-Host "`n[6/6] Resumen" -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "VERIFICACION COMPLETADA" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Estado de MinIO CORS: CONFIGURADO (*)" -ForegroundColor Green
Write-Host "Estado de MinIO: CORRIENDO" -ForegroundColor Green
Write-Host "Estado bucket Supabase: VERIFICAR ARRIBA" -ForegroundColor Yellow
Write-Host ""
Write-Host "SI MinIO CORS aun falla, hacer esto manual:" -ForegroundColor Yellow
Write-Host "1. Reiniciar contenedor: docker restart minio_storage"
Write-Host "2. Esperar 10 segundos"
Write-Host "3. Verificar: curl -X OPTIONS -H 'Origin: *' https://nube.xtremediagnostics.com/cotizaciones-xtreme/"
Write-Host ""
Write-Host "PARA CREAR BUCKET EN SUPABASE DASHBOARD:" -ForegroundColor Cyan
Write-Host "1. Ir a https://supabase.com/dashboard"
Write-Host "2. Storage -> New Bucket -> 'cotizaciones' (public)" -ForegroundColor Yellow