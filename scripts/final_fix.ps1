# Script para subir imágenes a MinIO usando el volumen directamente
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== UPLOAD VIA VOLUMEN ===" -ForegroundColor Cyan

# Verificar la ruta del volumen
Write-Host "1. Verificando volumen MinIO:" -ForegroundColor Yellow
$cmd = "docker volume inspect supabase-datos-chatwood_minio_data --format '{{.Mountpoint}}' 2>&1"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
$mountpoint = $resp.stdout.Trim()
Write-Host "  Mountpoint: $mountpoint"

# Verificar estructura del bucket
Write-Host "2. Verificando estructura bucket:" -ForegroundColor Yellow
$cmd2 = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/"
$encodedCmd2 = [System.Uri]::EscapeDataString($cmd2)
$resp2 = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd2" -Headers $headers -Method Get
Write-Host "  Structure: $($resp2.stdout)"

# Verificar el directorio dossier
Write-Host "3. Verificando directorio dossier:" -ForegroundColor Yellow
$cmd3 = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedCmd3 = [System.Uri]::EscapeDataString($cmd3)
$resp3 = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd3" -Headers $headers -Method Get
Write-Host "  Dossier: $($resp3.stdout)"

# Intentar copiar archivos directamente al volumen
$images = @("logo-sin-fondo.png", "3-4-copia.jpg", "collage-1.png", "collage-2.png", "collage-3.png", "portada-face.png")
$tmpDir = "C:\tmp\filedn_images"

Write-Host "4. Copiando archivos directamente:" -ForegroundColor Yellow
foreach ($img in $images) {
    $localPath = "$tmpDir\$img"
    if (Test-Path $localPath) {
        $size = (Get-Item $localPath).Length
        Write-Host "  $img : $size bytes" -ForegroundColor Gray
        
        # Intentar docker cp desde PowerShell local
        $cpCmd = "docker cp `"$localPath`" minio_storage:/tmp/$img"
        $encodedCpCmd = [System.Uri]::EscapeDataString($cpCmd)
        $cpResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCpCmd" -Headers $headers -Method Get
        
        if ($cpResp.code -eq 0) {
            Write-Host "  cp OK" -ForegroundColor Green
            
            # Verificar tamaño en contenedor
            $lsCmd = "docker exec minio_storage stat -c %s /tmp/$img"
            $encodedLsCmd = [System.Uri]::EscapeDataString($lsCmd)
            $lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedLsCmd" -Headers $headers -Method Get
            $containerSize = $lsResp.stdout.Trim()
            Write-Host "  Container size: $containerSize"
            
            if ($containerSize -eq $size) {
                # Subir a MinIO
                $mcCmd = "docker exec minio_storage mc cp /tmp/$img local2/cotizaciones-xtreme/dossier/$img"
                $encodedMcCmd = [System.Uri]::EscapeDataString($mcCmd)
                $mcResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedMcCmd" -Headers $headers -Method Get
                
                if ($mcResp.stdout -match "copied") {
                    Write-Host "  MinIO OK" -ForegroundColor Green
                } else {
                    Write-Host "  MinIO Error: $($mcResp.stdout)" -ForegroundColor Red
                }
            } else {
                Write-Host "  Size mismatch" -ForegroundColor Red
            }
            
            # Limpiar
            $rmCmd = "docker exec minio_storage rm /tmp/$img"
            $encodedRmCmd = [System.Uri]::EscapeDataString($rmCmd)
            Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedRmCmd" -Headers $headers -Method Get | Out-Null
        } else {
            Write-Host "  cp Error: $($cpResp.stderr)" -ForegroundColor Red
        }
    }
}

Write-Host "5. Verificando MinIO:" -ForegroundColor Yellow
$lsCmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedLsCmd = [System.Uri]::EscapeDataString($lsCmd)
$lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedLsCmd" -Headers $headers -Method Get
Write-Host $lsResp.stdout