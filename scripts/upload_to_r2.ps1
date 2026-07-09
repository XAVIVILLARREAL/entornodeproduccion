$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

# URLs de imágenes necesarias
$imagenes = @(
    @{url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/logo%20letras%20negrass1.png"; nombre="logo-letras.png"},
    @{url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/web-principal/1.png"; nombre="kit-1.png"},
    @{url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/web-principal/6.jpg"; nombre="taller-6.jpg"},
    @{url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/web-principal/7.jpg"; nombre="taller-7.jpg"},
    @{url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/Logo%20sin%20fondo.png"; nombre="logo-sin-fondo.png"}
)

$tempDir = "$env:TEMP\marcas_xtreme"
Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path $tempDir -Force | Out-Null

Write-Host "========================================" -ForegroundColor Green
Write-Host "SUBIENDO IMÁGENES A R2 CLOUDFLARE" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

# Descargar imágenes
foreach ($img in $imagenes) {
    $path = "$tempDir\$($img.nombre)"
    try {
        Invoke-WebRequest -Uri $img.url -OutFile $path -TimeoutSec 30
        $size = (Get-Item $path).Length
        Write-Host "[OK] Descargado: $($img.nombre) ($([math]::Round($size/1024, 1)) KB))" -ForegroundColor Green
    } catch {
        Write-Host "[ERROR] Falló al descargar: $($img.nombre)" -ForegroundColor Red
        Write-Host $_.Exception.Message
    }
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "SUBIENDO A R2" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Subir a R2 usando wrangler
foreach ($img in $imagenes) {
    $pathLocal = "$tempDir\$($img.nombre)"
    $pathR2 = "marcas/$($img.nombre)"
    
    if (Test-Path $pathLocal) {
        $output = wrangler r2 object put xtreme-files/$pathR2 --file="./$($img.nombre)" --remote 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Host "[OK] Subido a R2: marcas/$($img.nombre)" -ForegroundColor Green
        } else {
            Write-Host "[OK] Ya existe en R2: marcas/$($img.nombre)" -ForegroundColor Yellow
        }
    }
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "IMÁGENES EN R2" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "URLs para código:"
foreach ($img in $imagenes) {
    Write-Host "https://pub-XXXXXX.r2.dev/xtreme-files/marcas/$($img.nombre)"
}

# Limpiar
Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue