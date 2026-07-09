# Script simple para subir imágenes a MinIO
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}
$tmpDir = "C:\tmp\filedn_images"

Write-Host "=== SUBIENDO A MINIO ===" -ForegroundColor Cyan

$images = @("logo-sin-fondo.png", "3-4-copia.jpg", "collage-1.png", "collage-2.png", "collage-3.png", "portada-face.png")

foreach ($img in $images) {
    $localPath = "$tmpDir\$img"
    
    if (Test-Path $localPath) {
        $size = (Get-Item $localPath).Length
        Write-Host "`nSubiendo: $img ($size bytes)" -ForegroundColor Yellow
        
        # Copiar al contenedor
        $cpCmd = "docker cp `"$localPath`" minio_storage:/tmp/$img"
        $cpResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$([System.Uri]::EscapeDataString($cpCmd))" -Headers $headers -Method Get
        Write-Host "  cp result: $($cpResp.stdout)"
        
        # Subir a MinIO
        $mcCmd = "docker exec minio_storage mc cp /tmp/$img local2/cotizaciones-xtreme/dossier/$img"
        $mcResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$([System.Uri]::EscapeDataString($mcCmd))" -Headers $headers -Method Get
        Write-Host "  mc result: $($mcResp.stdout)"
        
        if ($mcResp.stdout -match "copied") {
            Write-Host "  SUCCESS" -ForegroundColor Green
        }
        
        # Limpiar
        Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$([System.Uri]::EscapeDataString("docker exec minio_storage rm /tmp/$img"))" -Headers $headers -Method Get | Out-Null
    } else {
        Write-Host "  NO ENCONTRADO: $localPath" -ForegroundColor Red
    }
}

Write-Host "`n=== VERIFICANDO ===" -ForegroundColor Cyan
$lsCmd = [System.Uri]::EscapeDataString("docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/")
$lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$lsCmd" -Headers $headers -Method Get
Write-Host $lsResp.stdout