# Script para subir imágenes a MinIO ejecutando en Windows
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== SUBIENDO A MINIO (desde Windows) ===" -ForegroundColor Cyan

$images = @("logo-sin-fondo.png", "3-4-copia.jpg", "collage-1.png", "collage-2.png", "collage-3.png", "portada-face.png")
$tmpDir = "C:\tmp\filedn_images"

# Primero, verificar las imágenes
Write-Host "Verificando imágenes:" -ForegroundColor Yellow
foreach ($img in $images) {
    $path = "$tmpDir\$img"
    if (Test-Path $path) {
        $size = (Get-Item $path).Length
        Write-Host "  $img : $size bytes" -ForegroundColor Green
    } else {
        Write-Host "  $img : NO ENCONTRADO" -ForegroundColor Red
    }
}

# Ahora, usar curl.exe directamente (PowerShell en Windows)
Write-Host "`nEjecutando curl.exe desde Windows:" -ForegroundColor Yellow

foreach ($img in $images) {
    $localPath = "$tmpDir\$img"
    
    if (Test-Path $localPath) {
        $size = (Get-Item $localPath).Length
        Write-Host "`nSubiendo: $img ($size bytes)" -ForegroundColor Cyan
        
        # Comando curl.exe en Windows
        $curlCmd = "curl.exe -X PUT `"http://localhost:9000/cotizaciones-xtreme/dossier/$img`" -H `"Content-Type: image/png`" -T `"$localPath`" --user `"admin:Produccion1520-`" -v"
        
        # Ejecutar comando usando el MCP server con PowerShell
        $psCmd = "curl.exe -X PUT `"http://localhost:9000/cotizaciones-xtreme/dossier/$img`" -H `"Content-Type: image/png`" -T `"$localPath`" --user `"admin:Produccion1520-`" 2>&1"
        $encodedCmd = [System.Uri]::EscapeDataString($psCmd)
        $resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
        
        Write-Host "  Resultado: $($resp.stdout)"
        if ($resp.code -ne 0) {
            Write-Host "  Error: $($resp.stderr)" -ForegroundColor Red
        }
    }
}

Write-Host "`n=== VERIFICANDO ===" -ForegroundColor Cyan
$lsCmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedLsCmd = [System.Uri]::EscapeDataString($lsCmd)
$lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedLsCmd" -Headers $headers -Method Get
Write-Host $lsResp.stdout