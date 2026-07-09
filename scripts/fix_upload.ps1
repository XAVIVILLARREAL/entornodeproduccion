# Script para limpiar y re-subir imágenes a MinIO
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== LIMPIAR Y RE-SUBIR A MINIO ===" -ForegroundColor Cyan

$images = @("logo-sin-fondo.png", "3-4-copia.jpg", "collage-1.png", "collage-2.png", "collage-3.png", "portada-face.png")
$tmpDir = "C:\tmp\filedn_images"

# Paso 1: Limpiar archivos inválidos en MinIO
Write-Host "1. Limpiando archivos inválidos:" -ForegroundColor Yellow
foreach ($img in $images) {
    $rmCmd = "docker exec minio_storage mc rm local2/cotizaciones-xtreme/dossier/$img --force 2>&1"
    $encodedCmd = [System.Uri]::EscapeDataString($rmCmd)
    $resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
    $stdout = $resp.stdout
    if ($stdout -match "Removed" -or $stdout -match "deleted") {
        Write-Host "  Eliminado: $img" -ForegroundColor Green
    } else {
        Write-Host "  Mensaje: $stdout"
    }
}

# Paso 2: Verificar imágenes locales
Write-Host "2. Verificando imágenes locales:" -ForegroundColor Yellow
foreach ($img in $images) {
    $path = "$tmpDir\$img"
    if (Test-Path $path) {
        $size = (Get-Item $path).Length
        $kbSize = [Math]::Round($size/1024)
        Write-Host "  $img : $kbSize KB" -ForegroundColor Green
    } else {
        Write-Host "  $img : NO ENCONTRADO" -ForegroundColor Red
    }
}

# Paso 3: Subir imágenes
Write-Host "3. Subiendo imágenes:" -ForegroundColor Yellow
foreach ($img in $images) {
    $localPath = "$tmpDir\$img"
    if (Test-Path $localPath) {
        $size = (Get-Item $localPath).Length
        Write-Host "Procesando: $img ($size bytes)" -ForegroundColor Cyan
        
        # Copiar al contenedor
        $cpCmd = "docker cp `"$localPath`" minio_storage:/tmp/$img"
        $encodedCpCmd = [System.Uri]::EscapeDataString($cpCmd)
        $cpResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCpCmd" -Headers $headers -Method Get
        
        if ($cpResp.code -eq 0) {
            Write-Host "  Copiado al contenedor" -ForegroundColor Green
            
            # Subir a MinIO
            $mcCmd = "docker exec minio_storage mc cp /tmp/$img local2/cotizaciones-xtreme/dossier/$img 2>&1"
            $encodedMcCmd = [System.Uri]::EscapeDataString($mcCmd)
            $mcResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedMcCmd" -Headers $headers -Method Get
            
            if ($mcResp.stdout -match "copied") {
                Write-Host "  Subido a MinIO" -ForegroundColor Green
            } else {
                Write-Host "  Error mc: $($mcResp.stdout)" -ForegroundColor Red
            }
            
            # Limpiar
            $rmCmd = "docker exec minio_storage rm /tmp/$img"
            $encodedRmCmd = [System.Uri]::EscapeDataString($rmCmd)
            Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedRmCmd" -Headers $headers -Method Get | Out-Null
        } else {
            Write-Host "  Error cp: $($cpResp.stderr)" -ForegroundColor Red
        }
    }
}

# Verificar
Write-Host "VERIFICANDO:" -ForegroundColor Cyan
$lsCmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedLsCmd = [System.Uri]::EscapeDataString($lsCmd)
$lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedLsCmd" -Headers $headers -Method Get
Write-Host $lsResp.stdout