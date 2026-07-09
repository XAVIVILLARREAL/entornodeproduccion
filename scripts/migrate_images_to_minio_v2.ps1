# Script para migrar imágenes de filedn.com a MinIO
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "MIGRACION DE IMAGENES A MINIO" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# Lista de imágenes a migrar
$images = @(
    @{src="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/Logo%20sin%20fondo.png"; dest="dossier/logo-sin-fondo.png"},
    @{src="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/web-principal/3-4%20copia.jpg"; dest="dossier/3-4-copia.jpg"},
    @{src="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/IMAGENES%20DOSSIER/Gemini_Generated_Image_cae45wcae45wcae4.png"; dest="dossier/collage-1.png"},
    @{src="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/IMAGENES%20DOSSIER/Gemini_Generated_Image_blhjheblhjheblhj.png"; dest="dossier/collage-2.png"},
    @{src="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/IMAGENES%20DOSSIER/Gemini_Generated_Image_pbwrlhpbwrlhpbwr.png"; dest="dossier/collage-3.png"},
    @{src="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/web-principal/1.png"; dest="dossier/collage-4.png"},
    @{src="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/IMAGENES%20DOSSIER/Portada%20face%20xtreme%20diagnostics.png"; dest="dossier/portada-face.png"}
)

# Crear carpeta temporal
Write-Host "`n[1/3] Preparando directorio temporal..." -ForegroundColor Yellow
$tmpDir = "C:\tmp\filedn_images"
if (-not (Test-Path $tmpDir)) {
    New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null
}
Write-Host "Directorio: $tmpDir"

# Descargar imágenes
Write-Host "`n[2/3] Descargando imagenes de filedn.com..." -ForegroundColor Yellow
$downloaded = 0
foreach ($img in $images) {
    $fileName = Split-Path $img.dest -Leaf
    $localPath = "$tmpDir\$fileName"
    
    Write-Host "  Descargando: $($img.src)" -ForegroundColor Gray
    try {
        Invoke-WebRequest -Uri $img.src -OutFile $localPath -UseBasicParsing -TimeoutSec 30
        $size = (Get-Item $localPath).Length
        Write-Host "    OK: $fileName ($size bytes)" -ForegroundColor Green
        $downloaded++
    } catch {
        Write-Host "    ERROR: $($_.Exception.Message)" -ForegroundColor Red
    }
}

Write-Host "`n$downloaded imagenes descargadas" -ForegroundColor Green

# Subir a MinIO
Write-Host "`n[3/3] Subiendo a MinIO..." -ForegroundColor Yellow
$uploaded = 0
foreach ($img in $images) {
    $fileName = Split-Path $img.dest -Leaf
    $localPath = "$tmpDir\$fileName"
    $minioPath = "cotizaciones-xtreme/$($img.dest)"
    
    if (Test-Path $localPath) {
        # Copiar archivo al contenedor
        $cpCmd = "docker cp `"$localPath`" minio_storage:/tmp/$fileName"
        Write-Host "  Copiando al contenedor: $fileName" -ForegroundColor Gray
        $cpResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$([System.Uri]::EscapeDataString($cpCmd))" -Headers $headers -Method Get
        
        # Subir a MinIO
        $mcCmd = "docker exec minio_storage mc cp /tmp/$fileName local2/$minioPath"
        Write-Host "  Subiendo a MinIO: $minioPath" -ForegroundColor Gray
        $mcResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$([System.Uri]::EscapeDataString($mcCmd))" -Headers $headers -Method Get
        
        if ($mcResp.stdout -match "copied") {
            Write-Host "    OK" -ForegroundColor Green
            $uploaded++
        } else {
            Write-Host "    ERROR: $($mcResp.stdout)" -ForegroundColor Red
        }
        
        # Limpiar archivo temporal del contenedor
        Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$([System.Uri]::EscapeDataString("docker exec minio_storage rm /tmp/$fileName"))" -Headers $headers -Method Get | Out-Null
    }
}

# Hacer públicas las imágenes
Write-Host "`nHaciendo publicas las imagenes..." -ForegroundColor Yellow
$pubCmd = "docker exec minio_storage mc anonymous set download local2/cotizaciones-xtreme/dossier/"
Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$([System.Uri]::EscapeDataString($pubCmd))" -Headers $headers -Method Get | Out-Null

# Resumen
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "MIGRACION COMPLETADA" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Imagenes descargadas: $downloaded"
Write-Host "Imagenes subidas a MinIO: $uploaded"
Write-Host ""
Write-Host "URLs nuevas en MinIO:" -ForegroundColor Yellow
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/dossier/logo-sin-fondo.png"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/dossier/3-4-copia.jpg"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/dossier/collage-1.png"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/dossier/collage-2.png"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/dossier/collage-3.png"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/dossier/collage-4.png"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/dossier/portada-face.png"