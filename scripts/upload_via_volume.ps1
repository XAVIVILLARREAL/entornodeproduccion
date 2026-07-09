# Script para subir imágenes a MinIO usando volumen Docker
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== SUBIENDO A MINIO (via volumen) ===" -ForegroundColor Cyan

# Crear directorio para el volumen
$volumeDir = "C:\tmp\minio-upload"
if (-not (Test-Path $volumeDir)) {
    New-Item -ItemType Directory -Path $volumeDir | Out-Null
}

# Copiar imágenes al directorio
$tmpDir = "C:\tmp\filedn_images"
$images = @("logo-sin-fondo.png", "3-4-copia.jpg", "collage-1.png", "collage-2.png", "collage-3.png", "portada-face.png")

Write-Host "`nCopiando imágenes al directorio de volumen:" -ForegroundColor Yellow
foreach ($img in $images) {
    $src = "$tmpDir\$img"
    $dest = "$volumeDir\$img"
    if (Test-Path $src) {
        Copy-Item -Path $src -Destination $dest -Force
        Write-Host "  Copiado: $img" -ForegroundColor Green
    }
}

# Crear y conectar contenedor temporal para transferir archivos
Write-Host "`nCreando contenedor de transferencia:" -ForegroundColor Yellow

# Primero crear un contenedor que tenga acceso al directorio
$createCmd = "docker create -v C:\tmp\minio-upload:/mnt/upload --name transfer-container alpine:latest"
$encodedCmd = [System.Uri]::EscapeDataString($createCmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host "Create response: $($resp.stdout)"

# Alternativa: usar el mismo directorio de datos de MinIO
Write-Host "`nVerificando directorio de datos de MinIO:" -ForegroundColor Yellow
$cmd = "docker exec minio_storage ls -la /data/"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host $resp.stdout

# Opción más simple: usar curl desde el contenedor para descargar imágenes directamente
Write-Host "`nDescargando imágenes directamente al contenedor:" -ForegroundColor Yellow

# URLs originales de filedn.com
$filedn_images = @(
    @{name="logo-sin-fondo.png"; url="https://erp.xtremediagnostics.com/images/logo-sin-fondo.png"},
    @{name="3-4-copia.jpg"; url="https://erp.xtremediagnostics.com/images/3-4-copia.jpg"},
    @{name="collage-1.png"; url="https://erp.xtremediagnostics.com/images/collage-1.png"},
    @{name="collage-2.png"; url="https://erp.xtremediagnostics.com/images/collage-2.png"},
    @{name="collage-3.png"; url="https://erp.xtremediagnostics.com/images/collage-3.png"},
    @{name="portada-face.png"; url="https://erp.xtremediagnostics.com/images/portada-face.png"}
)

foreach ($img in $filedn_images) {
    $name = $img.name
    $url = $img.url
    
    Write-Host "`nDescargando $name..." -ForegroundColor Cyan
    
    # Descargar usando curl en el contenedor
    $cmd = "docker exec minio_storage curl -s -o /tmp/$name '$url'"
    $encodedCmd = [System.Uri]::EscapeDataString($cmd)
    $resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
    Write-Host "  Download result: $($resp.stdout)"
    
    # Verificar que se descargó
    $cmd2 = "docker exec minio_storage ls -la /tmp/$name"
    $encodedCmd2 = [System.Uri]::EscapeDataString($cmd2)
    $resp2 = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd2" -Headers $headers -Method Get
    Write-Host "  File check: $($resp2.stdout)"
    
    if ($resp2.stdout -match "rw-r") {
        # Subir a MinIO
        Write-Host "  Subiendo a MinIO..." -ForegroundColor Yellow
        $mcCmd = "docker exec minio_storage mc cp /tmp/$name local2/cotizaciones-xtreme/dossier/$name"
        $encodedMcCmd = [System.Uri]::EscapeDataString($mcCmd)
        $mcResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedMcCmd" -Headers $headers -Method Get
        
        if ($mcResp.stdout -match "copied") {
            Write-Host "  ✅ Subido: $name" -ForegroundColor Green
        } else {
            Write-Host "  ❌ Error mc: $($mcResp.stdout)" -ForegroundColor Red
        }
        
        # Limpiar
        $rmCmd = "docker exec minio_storage rm /tmp/$name"
        $encodedRmCmd = [System.Uri]::EscapeDataString($rmCmd)
        Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedRmCmd" -Headers $headers -Method Get | Out-Null
    } else {
        Write-Host "  ❌ No se descargó correctamente" -ForegroundColor Red
    }
}

Write-Host "`n=== VERIFICANDO ===" -ForegroundColor Cyan
$lsCmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedLsCmd = [System.Uri]::EscapeDataString($lsCmd)
$lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedLsCmd" -Headers $headers -Method Get
Write-Host $lsResp.stdout