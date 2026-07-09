# Script para subir imágenes a MinIO usando el contenedor
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

Write-Host "=== SUBIENDO A MINIO (curl desde contenedor) ===" -ForegroundColor Cyan

# Primero verificar que podemos hacer curl desde el contenedor
$testCmd = "docker exec minio_storage curl --version 2>&1 | head -1"
$encodedCmd = [System.Uri]::EscapeDataString($testCmd)
$resp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host "Curl version: $($resp.stdout)"

# Descargar imágenes desde filedn y subir a MinIO
$images = @(
    @{name="logo-sin-fondo.png"; url="https://erp.xtremediagnostics.com/images/logo-sin-fondo.png"},
    @{name="3-4-copia.jpg"; url="https://erp.xtremediagnostics.com/images/3-4-copia.jpg"},
    @{name="collage-1.png"; url="https://erp.xtremediagnostics.com/images/collage-1.png"},
    @{name="collage-2.png"; url="https://erp.xtremediagnostics.com/images/collage-2.png"},
    @{name="collage-3.png"; url="https://erp.xtremediagnostics.com/images/collage-3.png"},
    @{name="portada-face.png"; url="https://erp.xtremediagnostics.com/images/portada-face.png"}
)

# Descargar cada imagen y subirla
foreach ($img in $images) {
    $name = $img.name
    $url = $img.url
    
    Write-Host "`nProcesando: $name" -ForegroundColor Yellow
    
    # Descargar desde el host (PowerShell)
    $localPath = "C:\tmp\$name"
    Write-Host "  Descargando desde: $url"
    
    try {
        Invoke-WebRequest -Uri $url -OutFile $localPath -UseBasicParsing
        $size = (Get-Item $localPath).Length
        Write-Host "  Descargado: $size bytes" -ForegroundColor Green
        
        # Ahora subir usando curl con credenciales desde el contenedor
        # Primero copiar el archivo al contenedor
        $cpCmd = "docker cp `"$localPath`" minio_storage:/tmp/$name"
        $encodedCmd = [System.Uri]::EscapeDataString($cpCmd)
        $cpResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
        
        if ($cpResp.code -eq 0) {
            Write-Host "  Copiado al contenedor" -ForegroundColor Green
            
            # Subir a MinIO usando mc
            $mcCmd = "docker exec minio_storage mc cp /tmp/$name local2/cotizaciones-xtreme/dossier/$name"
            $encodedCmd = [System.Uri]::EscapeDataString($mcCmd)
            $mcResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
            
            if ($mcResp.stdout -match "copied") {
                Write-Host "  ✅ Subido a MinIO" -ForegroundColor Green
            } else {
                Write-Host "  ❌ Error mc: $($mcResp.stdout)" -ForegroundColor Red
            }
            
            # Limpiar
            $rmCmd = "docker exec minio_storage rm /tmp/$name"
            $encodedCmd = [System.Uri]::EscapeDataString($rmCmd)
            Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get | Out-Null
        } else {
            Write-Host "  ❌ Error cp: $($cpResp.stderr)" -ForegroundColor Red
        }
        
    } catch {
        Write-Host "  ❌ Error descargando: $_" -ForegroundColor Red
    }
}

Write-Host "`n=== VERIFICANDO ===" -ForegroundColor Cyan
$lsCmd = "docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/"
$encodedCmd = [System.Uri]::EscapeDataString($lsCmd)
$lsResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host $lsResp.stdout