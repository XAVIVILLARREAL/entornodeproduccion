# Script para corregir campo fecha en estafeta_mirror
# Los registros tienen $precios en lugar de fechas

$KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjIwOTM1NDEyNjl9.ru0dohD7q8CszirK2BPrMOF7E-R-RDw7la4RbBl6vk8"
$URL = "https://full-supabase.xtremediagnostics.com"

Write-Host "Buscando registros con fecha corrupta..." -ForegroundColor Yellow

# Obtener registros donde fecha empieza con $
$response = Invoke-WebRequest -Uri "$URL/estafeta_mirror?fecha=like.`$*&select=guia_usa,fecha,precio,created_at" `
    -Headers @{"apikey"=$KEY;"Authorization"="Bearer $KEY"} `
    -UseBasicParsing

$registros = $response.Content | ConvertFrom-Json
Write-Host "Encontrados $($registros.Count) registros con fecha corrupta" -ForegroundColor Yellow

foreach ($reg in $registros) {
    Write-Host "Procesando: $($reg.guia_usa.Substring(0, [Math]::Min(10, $reg.guia_usa.Length)))... fecha actual: $($reg.fecha)" -ForegroundColor Cyan
    
    # Extraer fecha de created_at
    $fechaNueva = $reg.created_at -replace 'T.*', '' -replace '(\d{4})-(\d{2})-(\d{2})', '$3/$2/$1'
    
    $body = @{"fecha"=$fechaNueva} | ConvertTo-Json
    $patch = Invoke-WebRequest -Uri "$URL/estafeta_mirror?guia_usa=eq.$($reg.guia_usa)" `
        -Method PATCH `
        -Headers @{"apikey"=$KEY;"Authorization"="Bearer $KEY";"Content-Type"="application/json"} `
        -Body $body `
        -UseBasicParsing
    
    if ($patch.StatusCode -eq 204) {
        Write-Host "  OK - Fecha corregida a: $fechaNueva" -ForegroundColor Green
    } else {
        Write-Host "  ERROR: $($patch.StatusCode)" -ForegroundColor Red
    }
}

Write-Host "`nVerificando cambios..." -ForegroundColor Yellow
$verify = Invoke-WebRequest -Uri "$URL/estafeta_mirror?fecha=like.`$*&select=guia_usa,fecha" `
    -Headers @{"apikey"=$KEY;"Authorization"="Bearer $KEY"} `
    -UseBasicParsing
$quedan = ($verify.Content | ConvertFrom-Json).Count
Write-Host "Registros con fecha corrupta restantes: $quedan" -ForegroundColor $(if ($quedan -eq 0) {"Green"} else {"Red"})