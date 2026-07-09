# Script para verificar estado de MinIO y subir imágenes
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== VERIFICANDO MINIO ===" -ForegroundColor Cyan

# 1. Ver contenedores
Write-Host "`n1. Contenedores:" -ForegroundColor Yellow
$cmd = "docker ps -a --filter name=minio"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
try {
    $response = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
    Write-Host $response.stdout
} catch {
    Write-Host "Error: $_" -ForegroundColor Red
}

# 2. Ver todas las aliases de mc
Write-Host "`n2. Alias de mc:" -ForegroundColor Yellow
$cmd = "docker exec minio_storage mc alias list"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
try {
    $response = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
    Write-Host $response.stdout
} catch {
    Write-Host "Error: $_" -ForegroundColor Red
}

# 3. Ver buckets
Write-Host "`n3. Buckets:" -ForegroundColor Yellow
$cmd = "docker exec minio_storage mc ls"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
try {
    $response = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
    Write-Host $response.stdout
} catch {
    Write-Host "Error: $_" -ForegroundColor Red
}

# 4. Ver contenido del bucket cotizaciones-xtreme
Write-Host "`n4. Contenido cotizaciones-xtreme:" -ForegroundColor Yellow
$cmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
try {
    $response = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
    Write-Host $response.stdout
} catch {
    Write-Host "Error: $_" -ForegroundColor Red
}

# 5. Verificar si las imágenes existen en /tmp
Write-Host "`n5. Imágenes en /tmp:" -ForegroundColor Yellow
$cmd = "docker exec minio_storage ls -la /tmp/"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
try {
    $response = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
    Write-Host $response.stdout
} catch {
    Write-Host "Error: $_" -ForegroundColor Red
}