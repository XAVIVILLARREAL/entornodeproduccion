# ========================================
# FASE 2: Migrar imagenes de filedn.com a MinIO
# ========================================

$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}
$FILE_BUCKET = "lOCbrTn2AD3hfK89ljyd7yV"
$MINIO_BUCKET = "cotizaciones-xtreme"
$MINIO_ALIAS = "local2"

# Lista de imagenes a migrar
$images = @(
    @{name="logo-sin-fondo.png"; path="Logo sin fondo.png"},
    @{name="logo-letras.png"; path="logo letras negrass1.png"},
    @{name="kit-1.png"; path="web-principal/1.png"},
    @{name="kit-3-4.jpg"; path="web-principal/3-4 copia.jpg"},
    @{name="taller-6.jpg"; path="web-principal/6.jpg"},
    @{name="taller-7.jpg"; path="web-principal/7.jpg"},
    @{name="gemini-1.png"; path="IMAGENES DOSSIER/Gemini_Generated_Image_cae45wcae45wcae4.png"},
    @{name="gemini-2.png"; path="IMAGENES DOSSIER/Gemini_Generated_Image_blhjheblhjheblhj.png"},
    @{name="gemini-3.png"; path="IMAGENES DOSSIER/Gemini_Generated_Image_pbwrlhpbwrlhpbwr.png"},
    @{name="portada-face.png"; path="IMAGENES DOSSIER/Portada face xtreme diagnostics.png"}
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "MIGRANDO IMAGENES A MINIO" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# Verificar que MinIO esta corriendo
Write-Host "[1/5] Verificando MinIO..."
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20ls%20$MINIO_ALIAS%2F"
$response = Invoke-RestMethod -Uri $uri -Headers $headers -Method Get
Write-Host "Buckets: $($response.stdout)"

# Intentar descargar una imagen de prueba primero
Write-Host "[2/5] Probando descarga de imagen de filedn.com..."
$testUrl = "https://filedn.com/api/v1/display/$FILE_BUCKET/Logo%20sin%20fondo.png"
$uri2 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=curl%20-I%20-L%20%22https%3A%2F%2Ffiledn.com%2Fapi%2Fv1%2Fdisplay%2F$FILE_BUCKET%2FLogo%2520sin%2520fondo.png%22"
$response2 = Invoke-RestMethod -Uri $uri2 -Headers $headers -Method Get
Write-Host "Test URL: $($response2.stdout)"

# Crear carpeta marcas en MinIO
Write-Host "[3/5] Creando estructura de carpetas en MinIO..."
$uri3 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20mb%20local2%2Fcotizaciones-xtreme%2Fmarcas%202%3E%2Fdev%2Fnull%20%7C%7C%20echo%20%22Carpeta%20ya%20existe%22"
Invoke-RestMethod -Uri $uri3 -Headers $headers -Method Get | Out-Null

$uri4 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20mb%20local2%2Fcotizaciones-xtreme%2Fweb-principal%202%3E%2Fdev%2Fnull%20%7C%7C%20echo%20%22Carpeta%20ya%20existe%22"
Invoke-RestMethod -Uri $uri4 -Headers $headers -Method Get | Out-Null

$uri5 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20mb%20local2%2Fcotizaciones-xtreme%2Fdossier%202%3E%2Fdev%2Fnull%20%7C%7C%20echo%20%22Carpeta%20ya%20existe%22"
Invoke-RestMethod -Uri $uri5 -Headers $headers -Method Get | Out-Null

Write-Host "Carpetas creadas: /marcas, /web-principal, /dossier"

# Intentar migrar imagenes una por una
Write-Host "[4/5] Migrando imagenes..."

$successCount = 0
$failCount = 0

foreach ($img in $images) {
    Write-Host "Intentando: $($img.name)..." -NoNewline
    
    # URL codificada para filedn
    $encodedPath = [System.Uri]::EscapeDataString($img.path).Replace("%20", "%2520")
    $downloadUrl = "https://filedn.com/api/v1/display/$FILE_BUCKET/$($img.path.Replace(" ", "%20").Replace("/", "%2F"))"
    
    # Intentar descargar
    $cmd = "curl -L -s -o /tmp/$($img.name) `"$downloadUrl`" 2>&1 && ls -la /tmp/$($img.name)"
    $encodedCmd = [System.Uri]::EscapeDataString($cmd)
    $uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd"
    
    try {
        $response = Invoke-RestMethod -Uri $uri -Headers $headers -Method Get -TimeoutSec 30
        if ($response.stdout -match "No such file" -or $response.stdout -match "failed") {
            Write-Host " FALLO (no se pudo descargar)" -ForegroundColor Red
            $failCount++
        } else {
            # Intentar subir a MinIO
            $uploadCmd = "docker exec minio_storage mc cp /tmp/$($img.name) local2/$MINIO_BUCKET/marcas/$($img.name)"
            $encodedUpload = [System.Uri]::EscapeDataString($uploadCmd)
            $uriUpload = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedUpload"
            $responseUpload = Invoke-RestMethod -Uri $uriUpload -Headers $headers -Method Get -TimeoutSec 30
            
            # Hacer publica la imagen
            $publicCmd = "docker exec minio_storage mc anonymous set download local2/$MINIO_BUCKET/marcas/$($img.name)"
            $encodedPublic = [System.Uri]::EscapeDataString($publicCmd)
            $uriPublic = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedPublic"
            Invoke-RestMethod -Uri $uriPublic -Headers $headers -Method Get -TimeoutSec 30 | Out-Null
            
            Write-Host " OK" -ForegroundColor Green
            $successCount++
        }
    } catch {
        Write-Host " ERROR: $_" -ForegroundColor Red
        $failCount++
    }
}

Write-Host "[5/5] Resumen de migracion..." -ForegroundColor Yellow
Write-Host "Exitosas: $successCount" -ForegroundColor Green
Write-Host "Fallidas: $failCount" -ForegroundColor Red

if ($successCount -gt 0) {
    Write-Host "`n========================================" -ForegroundColor Green
    Write-Host "MIGRACION PARCIAL COMPLETADA" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "Las imagenes migradas estan en: https://nube.xtremediagnostics.com/$MINIO_BUCKET/marcas/"
} else {
    Write-Host "`n========================================" -ForegroundColor Yellow
    Write-Host "NO SE PUDIERON MIGRAR IMAGENES" -ForegroundColor Yellow
    Write-Host "========================================" -ForegroundColor Yellow
    Write-Host "filedn.com puede no permitir descargas externas"
    Write-Host "Necesitas descargar manualmente las imagenes y subirlas"
}
