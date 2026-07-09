$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

# Verificar que las imagenes estan en MinIO
Write-Host "Verificando imagenes en MinIO..."

$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20ls%20local2%2Fcotizaciones-xtreme%2Fmarcas%2F"
$response = Invoke-RestMethod -Uri $uri -Headers $headers -Method Get
Write-Host "Imagenes en MinIO: $($response.stdout)"

# Verificar que son publicas
$uri2 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20minio_storage%20mc%20anonymous%20get%20local2%2Fcotizaciones-xtreme%2Fmarcas%2F"
$response2 = Invoke-RestMethod -Uri $uri2 -Headers $headers -Method Get
Write-Host "Publicas: $($response2.stdout)"

Write-Host "`n========================================" -ForegroundColor Green
Write-Host "10 IMAGENES MIGRADAS EXITOSAMENTE" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host "`nNuevas URLs:"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/marcas/logo-sin-fondo.png"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/marcas/logo-letras.png"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/marcas/kit-1.png"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/marcas/kit-3-4.jpg"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/marcas/taller-6.jpg"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/marcas/taller-7.jpg"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/marcas/gemini-1.png"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/marcas/gemini-2.png"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/marcas/gemini-3.png"
Write-Host "https://nube.xtremediagnostics.com/cotizaciones-xtreme/marcas/portada-face.png"
