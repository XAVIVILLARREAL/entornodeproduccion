# Script para subir imágenes a MinIO usando MCP server y curl desde contenedor
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== SUBIENDO A MINIO (MCP + curl) ===" -ForegroundColor Cyan

$images = @("logo-sin-fondo.png", "3-4-copia.jpg", "collage-1.png", "collage-2.png", "collage-3.png", "portada-face.png")
$tmpDir = "C:\tmp\filedn_images"

# Verificar imágenes locales
Write-Host "Verificando imágenes:" -ForegroundColor Yellow
foreach ($img in $images) {
    $path = "$tmpDir\$img"
    if (Test-Path $path) {
        $size = (Get-Item $path).Length
        Write-Host "  $img : $size bytes" -ForegroundColor Green
    }
}

# Para cada imagen, necesitamos:
# 1. Copiarla al contenedor usando MCP
# 2. Subirla a MinIO

Write-Host "`nSubiendo imágenes:" -ForegroundColor Yellow

foreach ($img in $images) {
    $localPath = "$tmpDir\$img"
    
    if (Test-Path $localPath) {
        $size = (Get-Item $localPath).Length
        Write-Host "`nProcesando: $img ($size bytes)" -ForegroundColor Cyan
        
        # El archivo tiene los datos correctos - necesitamos enviarlo al contenedor
        # Opción: usar base64 encoding
        
        # Primero, codificar el archivo
        $fileBytes = [System.IO.File]::ReadAllBytes($localPath)
        $base64 = [Convert]::ToBase64String($fileBytes)
        
        Write-Host "  Archivo codificado: $($base64.Length) caracteres base64" -ForegroundColor Gray
        
        # Enviar al contenedor como base64
        # Usar el MCP server para ejecutar el comando
        $cmd = @"
echo '$base64' | base64 -d > /tmp/$img
"@
        
        $encodedCmd = [System.Uri]::EscapeDataString($cmd)
        $resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
        
        # Verificar el tamaño del archivo en el contenedor
        $lsCmd = "docker exec minio_storage ls -la /tmp/$img 2>&1"
        $encodedLsCmd = [System.Uri]::EscapeDataString($lsCmd)
        $lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedLsCmd" -Headers $headers -Method Get
        Write-Host "  En contenedor: $($lsResp.stdout)"
        
        # Si el tamaño es correcto, subir a MinIO
        if ($lsResp.stdout -match "$($size / 1024)") {
            Write-Host "  ✅ Tamaño correcto, subiendo a MinIO" -ForegroundColor Green
            
            $mcCmd = "docker exec minio_storage mc cp /tmp/$img local2/cotizaciones-xtreme/dossier/$img 2>&1"
            $encodedMcCmd = [System.Uri]::EscapeDataString($mcCmd)
            $mcResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedMcCmd" -Headers $headers -Method Get
            
            if ($mcResp.stdout -match "copied") {
                Write-Host "  ✅ Subido a MinIO" -ForegroundColor Green
            } else {
                Write-Host "  ❌ Error mc: $($mcResp.stdout)" -ForegroundColor Red
            }
            
            # Limpiar
            $rmCmd = "docker exec minio_storage rm /tmp/$img"
            $encodedRmCmd = [System.Uri]::EscapeDataString($rmCmd)
            Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedRmCmd" -Headers $headers -Method Get | Out-Null
        } else {
            Write-Host "  ❌ Tamaño incorrecto" -ForegroundColor Red
        }
    }
}

Write-Host "`n=== VERIFICANDO ===" -ForegroundColor Cyan
$lsCmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedLsCmd = [System.Uri]::EscapeDataString($lsCmd)
$lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedLsCmd" -Headers $headers -Method Get
Write-Host $lsResp.stdout