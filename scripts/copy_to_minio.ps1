# Script para encontrar y usar el volumen de MinIO
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== ENCONTRAR VOLUMEN DE MINIO ===" -ForegroundColor Cyan

# Buscar el volumen específico
$cmd = "docker volume inspect supabase-datos-chatwood_minio_data --format '{{.Mountpoint}}'"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host "Mountpoint: $($resp.stdout)"

# Extraer la ruta
$mountpoint = $resp.stdout.Trim()
Write-Host "Mountpoint extraido: $mountpoint" -ForegroundColor Yellow

# Verificar si podemos acceder desde Windows (WSL o Docker Desktop)
# Primero verificar la estructura del directorio
$cmd2 = "docker exec minio_storage ls -la /data/cotizaciones-xtreme/"
$encodedCmd2 = [System.Uri]::EscapeDataString($cmd2)
$resp2 = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd2" -Headers $headers -Method Get
Write-Host "Estructura MinIO: $($resp2.stdout)"

# Crear directorio dossier si no existe
$cmd3 = "docker exec minio_storage mkdir -p /data/cotizaciones-xtreme/dossier"
$encodedCmd3 = [System.Uri]::EscapeDataString($cmd3)
$resp3 = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd3" -Headers $headers -Method Get
Write-Host "mkdir: $($resp3.stdout)"

# Ahora tenemos las imágenes locales correctas en C:\tmp\filedn_images
# Necesitamos copiarlas directamente

Write-Host "`n=== COPIANDO ARCHIVOS ===" -ForegroundColor Cyan

# Verificar si el directorio de imágenes existe y tiene archivos válidos
$tmpDir = "C:\tmp\filedn_images"
$images = @("logo-sin-fondo.png", "3-4-copia.jpg", "collage-1.png", "collage-2.png", "collage-3.png", "portada-face.png")

foreach ($img in $images) {
    $path = "$tmpDir\$img"
    if (Test-Path $path) {
        $size = (Get-Item $path).Length
        Write-Host "$img : $size bytes" -ForegroundColor Green
    }
}

# Intentar usar docker cp desde Windows al contenedor MinIO
# Primero verificar la ruta de los archivos locales desde el contexto de Windows
$localImagesPath = "C:\tmp\filedn_images"

# Copiar cada archivo usando docker cp desde Windows
Write-Host "`n=== INTENTANDO DOCKER CP ===" -ForegroundColor Cyan

foreach ($img in $images) {
    $srcPath = "$localImagesPath\$img"
    if (Test-Path $srcPath) {
        $size = (Get-Item $srcPath).Length
        Write-Host "`nIntentando cp: $img ($size bytes)" -ForegroundColor Yellow
        
        # Intentar docker cp desde PowerShell (host)
        $cpCmd = "powershell -Command `"Copy-Item -Path '$srcPath' -Destination 'C:\tmp\$img' -Force; Write-Host 'Copiado a C:\tmp'""
        $encodedCmd = [System.Uri]::EscapeDataString($cpCmd)
        $resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
        Write-Host "  Result: $($resp.stdout)"
        
        # Ahora intentar docker cp
        $dockerCpCmd = "docker cp `"$srcPath`" minio_storage:/tmp/$img"
        $encodedCpCmd = [System.Uri]::EscapeDataString($dockerCpCmd)
        $cpResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCpCmd" -Headers $headers -Method Get
        
        if ($cpResp.code -eq 0) {
            Write-Host "  ✅ cp exitoso" -ForegroundColor Green
            
            # Verificar tamaño en contenedor
            $lsCmd = "docker exec minio_storage ls -la /tmp/$img"
            $encodedLsCmd = [System.Uri]::EscapeDataString($lsCmd)
            $lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedLsCmd" -Headers $headers -Method Get
            Write-Host "  Archivo: $($lsResp.stdout)"
            
            # Subir a MinIO
            $mcCmd = "docker exec minio_storage mc cp /tmp/$img local2/cotizaciones-xtreme/dossier/$img"
            $encodedMcCmd = [System.Uri]::EscapeDataString($mcCmd)
            $mcResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedMcCmd" -Headers $headers -Method Get
            
            if ($mcResp.stdout -match "copied") {
                Write-Host "  ✅ Subido a MinIO" -ForegroundColor Green
            } else {
                Write-Host "  Error mc: $($mcResp.stdout)" -ForegroundColor Red
            }
            
            # Limpiar
            $rmCmd = "docker exec minio_storage rm /tmp/$img"
            $encodedRmCmd = [System.Uri]::EscapeDataString($rmCmd)
            Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedRmCmd" -Headers $headers -Method Get | Out-Null
        } else {
            Write-Host "  ❌ cp falló: $($cpResp.stderr)" -ForegroundColor Red
        }
    }
}

Write-Host "`n=== VERIFICANDO ===" -ForegroundColor Cyan
$lsCmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedLsCmd = [System.Uri]::EscapeDataString($lsCmd)
$lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedLsCmd" -Headers $headers -Method Get
Write-Host $lsResp.stdout