# Script para subir imágenes a MinIO usando curl.exe
Write-Host "=== UPLOAD A MINIO VIA CURL ===" -ForegroundColor Cyan

$images = @("logo-sin-fondo.png", "3-4-copia.jpg", "collage-1.png", "collage-2.png", "collage-3.png", "portada-face.png")
$tmpDir = "C:\tmp\filedn_images"
$endpoint = "http://localhost:9000"
$user = "admin"
$pass = "Produccion1520-"

foreach ($img in $images) {
    $localPath = "$tmpDir\$img"
    if (Test-Path $localPath) {
        $size = (Get-Item $localPath).Length
        Write-Host "Subiendo: $img ($size bytes)" -ForegroundColor Yellow
        
        # Usar curl.exe para subir
        $cmd = "curl.exe -X PUT `"$endpoint/cotizaciones-xtreme/dossier/$img`" -T `"$localPath`" --user `"$user`:$pass`" --silent --show-error"
        
        # Ejecutar el comando
        $output = Invoke-Expression $cmd 2>&1
        
        if ($LASTEXITCODE -eq 0) {
            Write-Host "  OK" -ForegroundColor Green
        } else {
            Write-Host "  Error: $output" -ForegroundColor Red
        }
    }
}

Write-Host "Listo" -ForegroundColor Cyan