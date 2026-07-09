# Script para descargar imágenes directamente desde el contenedor
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== DESCARGAR DIRECTAMENTE AL CONTENEDOR ===" -ForegroundColor Cyan

$images = @("logo-sin-fondo.png", "3-4-copia.jpg", "collage-1.png", "collage-2.png", "collage-3.png", "portada-face.png")

# URLs de las imágenes en el ERP
$baseUrl = "https://erp.xtremediagnostics.com/images"

foreach ($img in $images) {
    $url = "$baseUrl/$img"
    Write-Host "Descargando: $img" -ForegroundColor Yellow
    
    # Descargar usando curl en el contenedor
    $cmd = "docker exec minio_storage curl -L -o /tmp/$img '$url' 2>&1"
    $encodedCmd = [System.Uri]::EscapeDataString($cmd)
    $resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
    Write-Host "  Download: $($resp.stdout)"
    
    # Verificar tamaño
    $lsCmd = "docker exec minio_storage stat -c %s /tmp/$img 2>&1"
    $encodedLsCmd = [System.Uri]::EscapeDataString($lsCmd)
    $lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedLsCmd" -Headers $headers -Method Get
    $size = $lsResp.stdout.Trim()
    Write-Host "  Tamanio: $size bytes" -ForegroundColor Gray
    
    if ([int]$size -gt 10000) {
        Write-Host "  OK, subiendo a MinIO" -ForegroundColor Green
        
        $mcCmd = "docker exec minio_storage mc cp /tmp/$img local2/cotizaciones-xtreme/dossier/$img 2>&1"
        $encodedMcCmd = [System.Uri]::EscapeDataString($mcCmd)
        $mcResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedMcCmd" -Headers $headers -Method Get
        
        if ($mcResp.stdout -match "copied") {
            Write-Host "  Subido a MinIO" -ForegroundColor Green
        } else {
            Write-Host "  Error mc: $($mcResp.stdout)" -ForegroundColor Red
        }
        
        $rmCmd = "docker exec minio_storage rm /tmp/$img"
        $encodedRmCmd = [System.Uri]::EscapeDataString($rmCmd)
        Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedRmCmd" -Headers $headers -Method Get | Out-Null
    } else {
        Write-Host "  Archivo pequeno/invalido" -ForegroundColor Red
    }
}

Write-Host "VERIFICANDO:" -ForegroundColor Cyan
$lsCmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedLsCmd = [System.Uri]::EscapeDataString($lsCmd)
$lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedLsCmd" -Headers $headers -Method Get
Write-Host $lsResp.stdout