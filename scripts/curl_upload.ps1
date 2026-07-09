# Script simple para subir imágenes a MinIO usando curl.exe
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== SUBIENDO A MINIO (curl directo) ===" -ForegroundColor Cyan

$images = @("logo-sin-fondo.png", "3-4-copia.jpg", "collage-1.png", "collage-2.png", "collage-3.png", "portada-face.png")
$tmpDir = "C:\tmp\filedn_images"

# Primero verificar las imágenes locales
Write-Host "Verificando imágenes locales:" -ForegroundColor Yellow
foreach ($img in $images) {
    $path = "$tmpDir\$img"
    if (Test-Path $path) {
        $size = (Get-Item $path).Length
        Write-Host "  $img : $size bytes" -ForegroundColor Green
    } else {
        Write-Host "  $img : NO ENCONTRADO" -ForegroundColor Red
    }
}

# Subir cada imagen usando curl.exe (el binario de curl, no Invoke-WebRequest)
Write-Host "`nSubiendo imágenes:" -ForegroundColor Yellow

foreach ($img in $images) {
    $localPath = "$tmpDir\$img"
    
    if (Test-Path $localPath) {
        $size = (Get-Item $localPath).Length
        Write-Host "`nSubiendo: $img ($size bytes)" -ForegroundColor Cyan
        
        # Usar curl.exe para subir
        $cmd = "curl.exe -X PUT `"http://localhost:9000/cotizaciones-xtreme/dossier/$img`" -H `"Content-Type: image/png`" -T `"$localPath`" --user admin:Produccion1520-"
        $encodedCmd = [System.Uri]::EscapeDataString($cmd)
        $resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
        
        Write-Host "  Resultado: $($resp.stdout)"
        if ($resp.stderr) {
            Write-Host "  Error: $($resp.stderr)" -ForegroundColor Red
        }
    }
}

Write-Host "`n=== VERIFICANDO ===" -ForegroundColor Cyan
$lsCmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedLsCmd = [System.Uri]::EscapeDataString($lsCmd)
$lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedLsCmd" -Headers $headers -Method Get
Write-Host $lsResp.stdout