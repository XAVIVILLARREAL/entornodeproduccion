# Script para subir imágenes usando docker cp desde el HOST Windows
# Nota: ejecutar con docker cp local, no desde MCP

Write-Host "=== UPLOAD DESDE HOST WINDOWS ===" -ForegroundColor Cyan

$images = @("logo-sin-fondo.png", "3-4-copia.jpg", "collage-1.png", "collage-2.png", "collage-3.png", "portada-face.png")
$tmpDir = "C:\tmp\filedn_images"

# Primero verificar que docker funciona desde PowerShell
Write-Host "Verificando docker:" -ForegroundColor Yellow
try {
    $null = docker ps --filter name=minio
    Write-Host "Docker OK" -ForegroundColor Green
} catch {
    Write-Host "Docker no disponible desde PowerShell local" -ForegroundColor Red
}

# Subir cada imagen
foreach ($img in $images) {
    $localPath = "$tmpDir\$img"
    if (Test-Path $localPath) {
        $size = (Get-Item $localPath).Length
        Write-Host "Procesando: $img ($size bytes)" -ForegroundColor Cyan
        
        # docker cp necesita ejecutarse en el host
        # Pero no tenemos acceso directo a docker desde este contexto
        # Necesitamos usar el MCP server de forma diferente
        
        # Alternativa: usar curl con la API de MinIO
        $curlCmd = "curl.exe -X PUT http://localhost:9000/cotizaciones-xtreme/dossier/$img -T `"$localPath`" --user admin:Produccion1520-"
        Write-Host "  Comando: $curlCmd"
    }
}

Write-Host "NOTA: Para subir, ejecutar desde PowerShell local del host Windows con acceso a docker" -ForegroundColor Yellow
Write-Host "Comando directo: docker cp `"$tmpDir\logo-sin-fondo.png`" minio_storage:/tmp/logo-sin-fondo.png" -ForegroundColor Cyan