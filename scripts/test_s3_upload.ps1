# Test S3 upload - verificar si el problema es el endpoint o las credenciales
# Ejecutar desde el servidor con modo dios

$accessKey = "PMVOF73TI5D7H0HQ0PX3"
$secretKey = "GyQgYLdOu8jp2KzAl58vy92EqTPS7DA+0KpiUz2l"

Write-Host "=== Test S3 Upload Configuration ==="

# Test 1: Verificar si el endpoint s3.xtremediagnostics.com responde
Write-Host "`n[1] Verificando endpoint s3.xtremediagnostics.com..."
try {
    $response = Invoke-WebRequest -Uri "https://s3.xtremediagnostics.com/" -Method HEAD -TimeoutSec 10 -UseBasicParsing
    Write-Host "Response: $($response.StatusCode)"
} catch {
    Write-Host "Error: $($_.Exception.Message)"
}

# Test 2: Verificar si el endpoint localhost:9000 (dentro del contenedor) funciona
Write-Host "`n[2] Verificando endpoint localhost:9000..."
$output = docker exec minio_storage sh -c "curl -s -I http://localhost:9000/minio/health/liveness"
Write-Host $output

# Test 3: Listar buckets usando las credenciales
Write-Host "`n[3] Listando buckets con mc..."
$output = docker exec minio_storage mc ls erp/
Write-Host $output

# Test 4: Crear archivo de test
Write-Host "`n[4] Creando archivo de test..."
$testContent = "Test content $(Get-Date)"
$testContent | Out-File -FilePath "C:/tmp/test_s3.txt" -Encoding utf8
docker cp C:/tmp/test_s3.txt minio_storage:/tmp/test_s3.txt

# Test 5: Subir archivo usando mc con credenciales
Write-Host "`n[5] Subiendo archivo con mc..."
$output = docker exec minio_storage mc cp /tmp/test_s3.txt erp/cotizaciones-xtreme/test-mc-upload.txt --debug
Write-Host $output

Write-Host "`n=== Test Complete ==="