# Script para limpiar y re-subir imágenes a MinIO
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== LIMPIAR Y RE-SUBIR A MINIO ===" -ForegroundColor Cyan

$images = @("logo-sin-fondo.png", "3-4-copia.jpg", "collage-1.png", "collage-2.png", "collage-3.png", "portada-face.png")
$tmpDir = "C:\tmp\filedn_images"

# Paso 1: Limpiar archivos inválidos en MinIO
Write-Host "`n1. Limpiando archivos inválidos:" -ForegroundColor Yellow
foreach ($img in $images) {
    $rmCmd = "docker exec minio_storage mc rm local2/cotizaciones-xtreme/dossier/$img --force 2>&1"
    $encodedCmd = [System.Uri]::EscapeDataString($rmCmd)
    $resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
    if ($resp.stdout -match "Removed" -or $resp.stdout -match "deleted") {
        Write-Host "  ✅ Eliminado: $img" -ForegroundColor Green
    } else {
        Write-Host "  ℹ️ $img: $($resp.stdout)" -ForegroundColor Gray
    }
}

# Paso 2: Verificar que las imágenes locales son correctas
Write-Host "`n2. Verificando imágenes locales:" -ForegroundColor Yellow
foreach ($img in $images) {
    $path = "$tmpDir\$img"
    if (Test-Path $path) {
        $size = (Get-Item $path).Length
        Write-Host "  $img : $([Math]::Round($size/1024)) KB" -ForegroundColor Green
    } else {
        Write-Host "  $img : NO ENCONTRADO" -ForegroundColor Red
    }
}

# Paso 3: Copiar archivos al contenedor y subir a MinIO
Write-Host "`n3. Subiendo imágenes:" -ForegroundColor Yellow

foreach ($img in $images) {
    $localPath = "$tmpDir\$img"
    
    if (Test-Path $localPath) {
        $size = (Get-Item $localPath).Length
        Write-Host "`nProcesando: $img ($(Math]::Round($size/1024)) KB)" -ForegroundColor Cyan
        
        # Copiar archivo al contenedor
        $cpCmd = "docker cp `"$localPath`" minio_storage:/tmp/$img"
        $encodedCpCmd = [System.Uri]::EscapeDataString($cpCmd)
        $cpResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCpCmd" -Headers $headers -Method Get
        
        if ($cpResp.code -eq 0) {
            Write-Host "  ✅ Copiado al contenedor" -ForegroundColor Green
            
            # Verificar tamaño en contenedor
            $lsCmd = "docker exec minio_storage stat -c %s /tmp/$img 2>&1"
            $encodedLsCmd = [System.Uri]::EscapeDataString($lsCmd)
            $lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedLsCmd" -Headers $headers -Method Get
            $containerSize = $lsResp.stdout.Trim()
            Write-Host "  Tamaño en contenedor: $containerSize bytes" -ForegroundColor Gray
            
            if ($containerSize -eq $size) {
                # Subir a MinIO
                $mcCmd = "docker exec minio_storage mc cp /tmp/$img local2/cotizaciones-xtreme/dossier/$img 2>&1"
                $encodedMcCmd = [System.Uri]::EscapeDataString($mcCmd)
                $mcResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedMcCmd" -Headers $headers -Method Get
                
                if ($mcResp.stdout -match "copied") {
                    Write-Host "  ✅ Subido a MinIO" -ForegroundColor Green
                } else {
                    Write-Host "  ❌ Error mc: $($mcResp.stdout)" -ForegroundColor Red
                }
            } else {
                Write-Host "  ❌ Tamaño incorrecto (esperado: $size, obtenido: $containerSize)" -ForegroundColor Red
            }
            
            # Limpiar
            $rmCmd = "docker exec minio_storage rm /tmp/$img"
            $encodedRmCmd = [System.Uri]::EscapeDataString($rmCmd)
            Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedRmCmd" -Headers $headers -Method Get | Out-Null
        } else {
            Write-Host "  ❌ Error cp: $($cpResp.stderr)" -ForegroundColor Red
        }
    }
}

# Paso 4: Verificar resultado
Write-Host "`n=== VERIFICANDO ===" -ForegroundColor Cyan
$lsCmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedLsCmd = [System.Uri]::EscapeDataString($lsCmd)
$lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedLsCmd" -Headers $headers -Method Get
Write-Host $lsResp.stdout