# Script para subir imágenes a MinIO copiando directamente al volumen
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== SUBIENDO A MINIO (copia directa al volumen) ===" -ForegroundColor Cyan

# Las imágenes ya están en C:\tmp\filedn_images con los tamaños correctos
# Necesitamos copiarlas directamente al directorio de datos de MinIO

$images = @(
    @{name="logo-sin-fondo.png"},
    @{name="3-4-copia.jpg"},
    @{name="collage-1.png"},
    @{name="collage-2.png"},
    @{name="collage-3.png"},
    @{name="portada-face.png"}
)

# Verificar imágenes locales primero
Write-Host "`nVerificando imágenes locales:" -ForegroundColor Yellow
$tmpDir = "C:\tmp\filedn_images"
foreach ($img in $images) {
    $path = "$tmpDir\$($img.name)"
    if (Test-Path $path) {
        $size = (Get-Item $path).Length
        Write-Host "  $($img.name): $size bytes" -ForegroundColor Green
    }
}

# Obtener la ruta del volumen de MinIO
Write-Host "`nIdentificando volumen de MinIO:" -ForegroundColor Yellow
$cmd = "docker inspect minio_storage --format '{{range .Mounts}}{{.Source}} -> {{.Destination}}{{println}}{{end}}'"
$encodedCmd = [System.Uri]::EscapeDataString($cmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host "Mount: $($resp.stdout)"

# Extraer la ruta del volumen
$volumePath = "C:\ProgramData\docker\volumes\supabase-datos-chatwood_minio_data\_data"
if (Test-Path $volumePath) {
    Write-Host "Volumen encontrado: $volumePath" -ForegroundColor Green
    
    # Copiar archivos directamente
    Write-Host "`nCopiando archivos al volumen:" -ForegroundColor Yellow
    foreach ($img in $images) {
        $src = "$tmpDir\$($img.name)"
        $dest = "$volumePath\cotizaciones-xtreme\dossier\$($img.name)"
        
        if (Test-Path $src) {
            # Crear directorio si no existe
            $destDir = Split-Path -Parent $dest
            if (-not (Test-Path $destDir)) {
                New-Item -ItemType Directory -Path $destDir -Force | Out-Null
            }
            
            Copy-Item -Path $src -Destination $dest -Force
            $size = (Get-Item $dest).Length
            Write-Host "  Copiado: $($img.name) ($size bytes)" -ForegroundColor Green
        } else {
            Write-Host "  NO ENCONTRADO: $src" -ForegroundColor Red
        }
    }
    
    # Forzar a MinIO a escanear los archivos
    Write-Host "`nForzando rescan de MinIO:" -ForegroundColor Yellow
    $cmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
    $encodedCmd = [System.Uri]::EscapeDataString($cmd)
    $resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
    Write-Host $resp.stdout
    
} else {
    Write-Host "Volumen NO encontrado en: $volumePath" -ForegroundColor Red
    
    # Listar todos los volúmenes de Docker
    Write-Host "`nListando volúmenes:" -ForegroundColor Yellow
    $cmd = "docker volume ls"
    $encodedCmd = [System.Uri]::EscapeDataString($cmd)
    $resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
    Write-Host $resp.stdout
}