# Script final para subir imágenes a MinIO
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== UPLOAD FINAL A MINIO ===" -ForegroundColor Cyan

$images = @("logo-sin-fondo.png", "3-4-copia.jpg", "collage-1.png", "collage-2.png", "collage-3.png", "portada-face.png")
$tmpDir = "C:\tmp\filedn_images"

# Verificar que las imágenes existen y tienen el tamaño correcto
Write-Host "1. Verificando imágenes locales:" -ForegroundColor Yellow
foreach ($img in $images) {
    $path = "$tmpDir\$img"
    if (Test-Path $path) {
        $size = (Get-Item $path).Length
        Write-Host "  $img : $size bytes" -ForegroundColor Green
    } else {
        Write-Host "  $img : NO ENCONTRADO" -ForegroundColor Red
    }
}

# Verificar si hay acceso a localhost:9000
Write-Host "2. Verificando acceso a MinIO API:" -ForegroundColor Yellow
$cmd = "curl -s -o /dev/null -w '%{http_code}' http://localhost:9000/minio/health/live"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host "  MinIO health: $($resp.stdout)"

# Verificar acceso a la URL pública
Write-Host "3. Verificando URL pública:" -ForegroundColor Yellow
$cmd2 = "curl -s -o /dev/null -w '%{http_code}' https://s3.xtremediagnostics.com/"
$encodedCmd2 = [System.Uri]::EscapeDataString($cmd2)
$resp2 = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd2" -Headers $headers -Method Get
Write-Host "  Public URL: $($resp2.stdout)"

# Intentar upload usando curl con la URL pública
Write-Host "4. Intentando upload a URL pública:" -ForegroundColor Yellow

foreach ($img in $images) {
    $localPath = "$tmpDir\$img"
    if (Test-Path $localPath) {
        $size = (Get-Item $localPath).Length
        
        # curl.exe desde PowerShell
        $curlCmd = "curl.exe -X PUT `"https://s3.xtremediagnostics.com/cotizaciones-xtreme/dossier/$img`" -T `"$localPath`" --user `"admin:Produccion1520-`" --insecure -v 2>&1 | Select-String -Pattern 'HTTP|error|Error' | Select-Object -First 5"
        
        Write-Host "  Subiendo $img..." -ForegroundColor Cyan
        
        $proc = Start-Process -FilePath "cmd.exe" -ArgumentList "/c curl.exe -X PUT `"https://s3.xtremediagnostics.com/cotizaciones-xtreme/dossier/$img`" -T `"$localPath`" --user `"admin:Produccion1520-`" --insecure" -NoNewWindow -Wait -PassThru
        Write-Host "  Exit code: $($proc.ExitCode)" -ForegroundColor Gray
    }
}

Write-Host "5. Verificando MinIO:" -ForegroundColor Yellow
$lsCmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedLsCmd = [System.Uri]::EscapeDataString($lsCmd)
$lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedLsCmd" -Headers $headers -Method Get
Write-Host $lsResp.stdout