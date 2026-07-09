# Script para subir imágenes a MinIO usando mc con credenciales admin
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}
$tmpDir = "C:\tmp\filedn_images"

Write-Host "=== SUBIENDO A MINIO (v2) ===" -ForegroundColor Cyan

$images = @("logo-sin-fondo.png", "3-4-copia.jpg", "collage-1.png", "collage-2.png", "collage-3.png", "portada-face.png")

foreach ($img in $images) {
    $localPath = "$tmpDir\$img"
    
    if (Test-Path $localPath) {
        $size = (Get-Item $localPath).Length
        Write-Host "`nSubiendo: $img ($size bytes)" -ForegroundColor Yellow
        
        # Copiar al contenedor usando la API
        $cpCmd = "docker cp `"$localPath`" minio_storage:/tmp/$img"
        $encodedCmd = [System.Uri]::EscapeDataString($cpCmd)
        $cpResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
        
        if ($cpResp.code -eq 0) {
            Write-Host "  Copiado al contenedor" -ForegroundColor Green
            
            # Verificar que existe en /tmp
            $lsCmd = "docker exec minio_storage ls -la /tmp/$img"
            $encodedCmd = [System.Uri]::EscapeDataString($lsCmd)
            $lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
            Write-Host "  Verificado: $($lsResp.stdout)"
            
            # Subir a MinIO usando alias local2 (admin/Produccion1520-)
            $mcCmd = "docker exec minio_storage mc cp /tmp/$img local2/cotizaciones-xtreme/dossier/$img"
            $encodedCmd = [System.Uri]::EscapeDataString($mcCmd)
            $mcResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
            
            if ($mcResp.stdout -match "copied") {
                Write-Host "  SUCCESS - Subido a MinIO" -ForegroundColor Green
            } else {
                Write-Host "  ERROR mc: $($mcResp.stdout) $($mcResp.stderr)" -ForegroundColor Red
            }
            
            # Limpiar /tmp
            $rmCmd = "docker exec minio_storage rm /tmp/$img"
            $encodedCmd = [System.Uri]::EscapeDataString($rmCmd)
            Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get | Out-Null
        } else {
            Write-Host "  ERROR cp: $($cpResp.stderr)" -ForegroundColor Red
        }
    } else {
        Write-Host "  NO ENCONTRADO: $localPath" -ForegroundColor Red
    }
}

Write-Host "`n=== VERIFICANDO ===" -ForegroundColor Cyan
$lsCmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedCmd = [System.Uri]::EscapeDataString($lsCmd)
$lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host $lsResp.stdout