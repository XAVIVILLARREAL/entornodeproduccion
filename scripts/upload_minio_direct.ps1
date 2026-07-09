# Script para subir imágenes a MinIO descargando directamente al contenedor
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== SUBIENDO A MINIO (directo desde contenedor) ===" -ForegroundColor Cyan

# Credenciales MinIO (alias local2)
$MINIO_USER = "admin"
$MINIO_PASS = "Produccion1520-"

# URLs de las imágenes (estas deberían funcionar)
$images = @(
    @{name="logo-sin-fondo.png"},
    @{name="3-4-copia.jpg"},
    @{name="collage-1.png"},
    @{name="collage-2.png"},
    @{name="collage-3.png"},
    @{name="portada-face.png"}
)

# Primero verificar que tenemos las imágenes en el host local
Write-Host "`nVerificando imágenes locales:" -ForegroundColor Yellow
$tmpDir = "C:\tmp\filedn_images"
foreach ($img in $images) {
    $path = "$tmpDir\$($img.name)"
    if (Test-Path $path) {
        $size = (Get-Item $path).Length
        Write-Host "  $($img.name): $size bytes" -ForegroundColor Green
    } else {
        Write-Host "  $($img.name): NO ENCONTRADO" -ForegroundColor Red
    }
}

# Verificar que mc está funcionando
Write-Host "`nVerificando mc:" -ForegroundColor Yellow
$cmd = "docker exec minio_storage mc alias list local2"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host $resp.stdout

# Verificar si hay volúmenes montados
Write-Host "`nVerificando volúmenes:" -ForegroundColor Yellow
$cmd = "docker inspect minio_storage --format '{{range .Mounts}}{{.Source}} -> {{.Destination}}{{println}}{{end}}'"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host $resp.stdout

# Verificar el contenido de C: desde el contenedor
Write-Host "`nVerificando acceso a C: desde contenedor:" -ForegroundColor Yellow
$cmd = "docker exec minio_storage ls /mnt/c/tmp/filedn_images/ 2>/dev/null || echo 'No hay acceso a C:\tmp'"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host $resp.stdout

# Intentar crear un volumen compartido
Write-Host "`nIntentando crear volumen compartido:" -ForegroundColor Yellow
$cmd = "docker volume create --name erp-images 2>&1 || echo 'Volumen ya existe'"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host $resp.stdout

# Alternativa: usar la API de MinIO directamente desde el contenedor con curl
Write-Host "`nSubiendo imágenes usando curl desde el contenedor:" -ForegroundColor Yellow

foreach ($img in $images) {
    $name = $img.name
    
    # Detectar content-type
    if ($name -match "\.png$") { $ctype = "image/png" }
    elseif ($name -match "\.jpg$") { $ctype = "image/jpeg" }
    else { $ctype = "application/octet-stream" }
    
    Write-Host "`nSubiendo: $name" -ForegroundColor Cyan
    
    # Intentar upload directo usando curl desde el host
    # Primero crear un archivo temporal con el contenido
    $localPath = "$tmpDir\$name"
    if (Test-Path $localPath) {
        $fileBytes = [System.IO.File]::ReadAllBytes($localPath)
        $base64Content = [Convert]::ToBase64String($fileBytes)
        
        # Enviar el archivo como base64 al contenedor
        $uploadCmd = @"
echo '$base64Content' | base64 -d > /tmp/$name && docker exec minio_storage mc cp /tmp/$name local2/cotizaciones-xtreme/dossier/$name
"@
        
        $encodedCmd = [System.Uri]::EscapeDataString($uploadCmd)
        $resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
        
        if ($resp.stdout -match "copied") {
            Write-Host "  ✅ Subido: $name" -ForegroundColor Green
        } else {
            Write-Host "  ❌ Error: $($resp.stdout)" -ForegroundColor Red
        }
        
        # Limpiar
        $rmCmd = "rm /tmp/$name 2>/dev/null || true"
        $encodedCmd = [System.Uri]::EscapeDataString($rmCmd)
        Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get | Out-Null
    } else {
        Write-Host "  ❌ No encontrado: $localPath" -ForegroundColor Red
    }
}

Write-Host "`n=== VERIFICANDO ===" -ForegroundColor Cyan
$lsCmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedCmd = [System.Uri]::EscapeDataString($lsCmd)
$lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host $lsResp.stdout