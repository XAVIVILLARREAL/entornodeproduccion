# =====================================================================
# SCRIPT: Migrar imagenes de filedn.com a Cloudflare R2
# =====================================================================

Set-Location "c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI"

Write-Host "------------------------------------------------------------"
Write-Host "MIGRACION DE IMAGENES filedn.com -> R2 xtreme-files"
Write-Host "------------------------------------------------------------"

# Crear directorio temporal
$TempDir = "$env:TEMP\xtreme-images-migrate"
if (Test-Path $TempDir) {
    Remove-Item $TempDir -Recurse -Force
}
New-Item -ItemType Directory -Path $TempDir -Force | Out-Null

# Lista de imagenes
$images = @(
    @{Url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/Logo%20sin%20fondo.png"; R2Path="dossier/Logo%20sin%20fondo.png"},
    @{Url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/web-principal/3-4%20copia.jpg"; R2Path="dossier/web-principal-3-4-copia.jpg"},
    @{Url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/IMAGENES%20DOSSIER/Gemini_Generated_Image_cae45wcae45wcae4.png"; R2Path="dossier/Gemini_Generated_Image_cae45wcae45wcae4.png"},
    @{Url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/IMAGENES%20DOSSIER/Gemini_Generated_Image_blhjheblhjheblhj.png"; R2Path="dossier/Gemini_Generated_Image_blhjheblhjheblhj.png"},
    @{Url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/IMAGENES%20DOSSIER/Gemini_Generated_Image_pbwrlhpbwrlhpbwr.png"; R2Path="dossier/Gemini_Generated_Image_pbwrlhpbwrlhpbwr.png"},
    @{Url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/web-principal/1.png"; R2Path="dossier/web-principal-1.png"},
    @{Url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/IMAGENES%20DOSSIER/Portada%20face%20xtreme%20diagnostics.png"; R2Path="dossier/Portada%20face%20xtreme%20diagnostics.png"},
    @{Url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/icono.png"; R2Path="logos/icono.png"},
    @{Url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/logo%20letras%20negrass1.png"; R2Path="logos/logo%20letras%20negrass1.png"},
    @{Url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/web-principal/7.jpg"; R2Path="dossier/web-principal-7.jpg"},
    @{Url="https://filedn.com/lOCbrTn2AD3hfK89ljyd7yV/web-principal/6.jpg"; R2Path="dossier/web-principal-6.jpg"}
)

Write-Host ""
Write-Host "Total de imagenes: $($images.Count)"
Write-Host ""

$successCount = 0
$failCount = 0

foreach ($img in $images) {
    $fileName = Split-Path $img.R2Path -Leaf
    $tempFile = Join-Path $TempDir $fileName
    
    Write-Host "Descargando: $($img.Url)"
    
    try {
        $response = Invoke-WebRequest -Uri $img.Url -OutFile $tempFile -TimeoutSec 30
        
        if ((Test-Path $tempFile) -and (Get-Item $tempFile).Length -gt 0) {
            $fileSize = [math]::Round((Get-Item $tempFile).Length / 1KB, 1)
            Write-Host "  Descargado ($fileSize KB)"
            
            # Subir a R2
            $uploadCmd = "wrangler r2 object put xtreme-files/$($img.R2Path) --file=""$tempFile"" --remote"
            Invoke-Expression $uploadCmd | Out-Null
            
            if ($LASTEXITCODE -eq 0) {
                Write-Host "  Subido a R2 OK" -ForegroundColor Green
                $successCount++
            } else {
                Write-Host "  Error al subir a R2" -ForegroundColor Red
                $failCount++
            }
            
            Remove-Item $tempFile -Force -ErrorAction SilentlyContinue
        } else {
            Write-Host "  Archivo vacio" -ForegroundColor Red
            $failCount++
        }
    } catch {
        Write-Host "  Error: $($_.Exception.Message)" -ForegroundColor Red
        $failCount++
    }
}

Write-Host ""
Write-Host "------------------------------------------------------------"
Write-Host "RESUMEN"
Write-Host "------------------------------------------------------------"
Write-Host "Exitosos: $successCount" -ForegroundColor Green
Write-Host "Fallidos: $failCount" -ForegroundColor $(if ($failCount -gt 0) { "Red" } else { "Green" })
Write-Host ""
Write-Host "Nuevas URLs R2:"
Write-Host ""

$R2_URL_BASE = "https://pub-c00f175ffd87599332aa9695fe52717f.r2.dev/xtreme-files/"

Write-Host "// DossierTemplateV2.tsx"
Write-Host 'CorsImage src="' + $R2_URL_BASE + 'dossier/Logo%20sin%20fondo.png"'
Write-Host 'CorsImage src="' + $R2_URL_BASE + 'dossier/web-principal-3-4-copia.jpg"'
Write-Host 'CorsImage src="' + $R2_URL_BASE + 'dossier/Gemini_Generated_Image_cae45wcae45wcae4.png"'
Write-Host 'CorsImage src="' + $R2_URL_BASE + 'dossier/Gemini_Generated_Image_blhjheblhjheblhj.png"'
Write-Host 'CorsImage src="' + $R2_URL_BASE + 'dossier/Gemini_Generated_Image_pbwrlhpbwrlhpbwr.png"'
Write-Host 'CorsImage src="' + $R2_URL_BASE + 'dossier/web-principal-1.png"'
Write-Host 'CorsImage src="' + $R2_URL_BASE + 'dossier/Portada%20face%20xtreme%20diagnostics.png"'

# Limpiar
Remove-Item $TempDir -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "------------------------------------------------------------"
Write-Host "Migracion completada"
Write-Host "------------------------------------------------------------"
