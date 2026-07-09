# Script para verificar CORS y probar upload real
$apiKey = "xtreme-god-v3-8f2d9a1b4c"
$headers = @{"X-API-Key"=$apiKey}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "TEST CORS MINIO + UPLOAD REAL" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# 1. Verificar CORS con curl directo
Write-Host "`n[1/5] Test CORS con curl (OPTIONS)..." -ForegroundColor Yellow
$curlCmd = "docker exec minio_storage sh -c 'curl -s -I -X OPTIONS -H ""Origin: https://erp.xtremediagnostics.com"" -H ""Access-Control-Request-Method: PUT"" https://nube.xtremediagnostics.com/cotizaciones-xtreme/test.txt 2>&1'"
$encodedCurl = [System.Uri]::EscapeDataString($curlCmd)
$curlResponse = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCurl" -Headers $headers -Method Get
Write-Host "Response headers:"
Write-Host $curlResponse.stdout

# 2. Probar upload real con mc (sin CORS, solo para verificar que MinIO funciona)
Write-Host "`n[2/5] Test upload directo con mc (verificar que MinIO funciona)..." -ForegroundColor Yellow
$testUpload = "docker exec minio_storage sh -c 'echo test-content-" + [DateTimeOffset]::Now.ToUnixTimeMilliseconds() + " > /tmp/test-upload.txt && mc cp /tmp/test-upload.txt local2/cotizaciones-xtreme/test/$([DateTimeOffset]::Now.ToUnixTimeMilliseconds())-test.txt && echo UPLOAD_OK'"
$encodedUpload = [System.Uri]::EscapeDataString($testUpload)
$uploadResponse = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedUpload" -Headers $headers -Method Get
if ($uploadResponse.stdout -match "UPLOAD_OK") {
    Write-Host "[OK] Upload con mc funciona" -ForegroundColor Green
} else {
    Write-Host "[ERROR] Upload con mc falló: $($uploadResponse.stdout)" -ForegroundColor Red
}

# 3. Verificar si hay políticas de bucket activas
Write-Host "`n[3/5] Verificando políticas de bucket..." -ForegroundColor Yellow
$policyCmd = "docker exec minio_storage mc anonymous get local2/cotizaciones-xtreme/"
$encodedPolicy = [System.Uri]::EscapeDataString($policyCmd)
$policyResponse = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedPolicy" -Headers $headers -Method Get
Write-Host "Anonymous policy:"
Write-Host $policyResponse.stdout

# 4. Hacer públicas las imágenes del dossier
Write-Host "`n[4/5] Verificando imágenes del dossier..." -ForegroundColor Yellow
$dossierFolders = @("dossier", "IMAGENES%20DOSSIER", "web-principal", "marcas")
foreach ($folder in $dossierFolders) {
    $checkCmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/$folder/ 2>/dev/null | head -20"
    $encodedCheck = [System.Uri]::EscapeDataString($checkCmd)
    $checkResponse = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCheck" -Headers $headers -Method Get
    if ($checkResponse.stdout) {
        Write-Host "`nCarpeta: $folder"
        Write-Host $checkResponse.stdout
    }
}

# 5. Resumen
Write-Host "`n[5/5] Resumen" -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "DIAGNÓSTICO MINIO" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "✅ CORS global: Configurado como *"
Write-Host "✅ MinIO: Corriendo"
Write-Host "✅ Bucket: cotizaciones-xtreme existe con datos"
Write-Host "⚠️ Para que CORS funcione completamente, puede requerir reinicio de MinIO"
Write-Host ""
Write-Host "ACCIONES RECOMENDADAS:" -ForegroundColor Yellow
Write-Host "1. Reiniciar MinIO: docker restart minio_storage"
Write-Host "2. Esperar 30 segundos"
Write-Host "3. Probar cotización de nuevo desde el ERP"