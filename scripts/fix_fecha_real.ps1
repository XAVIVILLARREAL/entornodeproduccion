# Fix: Campo "fecha" tiene valor incorrecto (precio con $)
# Los 10 registros actualizados hoy tienen fecha="$XXX.XX" en lugar de fecha real

Write-Host "=== CORRIGIENDO CAMPO FECHA INCORRECTO ===" -ForegroundColor Cyan

$headers = @{
    'apikey'='eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjIwOTM1NDEyNjl9.ru0dohD7q8CszirK2BPrMOF7E-R-RDw7la4RbBl6vk8'
    'Authorization'='Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjIwOTM1NDEyNjl9.ru0dohD7q8CszirK2BPrMOF7E-R-RDw7la4RbBl6vk8'
    'Content-Type'='application/json'
    'Prefer'='return=representation'
}

# Las fechas correctas basadas en los datos de la BD (created_at = 28/04/2026 para la mayoría)
# Los registros actualizados hoy tienen created_at del 28 de abril
$mapeo_fechas = @{
    "1ZW8X8690374616144" = "28/04/2026"
    "1Z78Y5W70395025321" = "28/04/2026"
    "4207804188139434608106244953145297" = "28/04/2026"
    "9622001900009596364000399974175950" = "28/04/2026"
    "9622001900008524261900399988561951" = "28/04/2026"
    "9622001900008524261900380128747053" = "28/04/2026"
    "9632080400203686836600870530051933" = "28/04/2026"
    "1Z2E4A32YW97564423" = "28/04/2026"
    "4207804188139434608106244023337638" = "28/04/2026"
    "420780419434636106196317352656" = "14/05/2026"  # Este es más reciente
}

$corregidos = 0
foreach ($guia in $mapeo_fechas.Keys) {
    $fecha_correcta = $mapeo_fechas[$guia]
    
    $body = @{
        "fecha" = $fecha_correcta
    } | ConvertTo-Json -Compress
    
    $url = "https://full-supabase.xtremediagnostics.com/estafeta_mirror?guia_usa=eq.$guia"
    
    try {
        $response = Invoke-WebRequest -Uri $url -Method PATCH -Headers $headers -Body $body -UseBasicParsing
        Write-Host "[OK] $guia -> $fecha_correcta" -ForegroundColor Green
        $corregidos++
    } catch {
        Write-Host "[FAIL] $guia : $_" -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "=== RESUMEN ===" -ForegroundColor Cyan
Write-Host "Registros corregidos: $corregidos" -ForegroundColor Green

# Verificar que los precios siguen bien
Write-Host ""
Write-Host "=== VERIFICANDO DATOS CORREGIDOS ===" -ForegroundColor Yellow
$check = Invoke-WebRequest -Uri "https://full-supabase.xtremediagnostics.com/estafeta_mirror?guia_usa=in.(%221ZW8X8690374616144%22,%221Z78Y5W70395025321%22,%224207804188139434608106244953145297%22)&select=guia_usa,fecha,precio" -Headers $headers -UseBasicParsing | ConvertFrom-Json
foreach ($r in $check) {
    Write-Host "  $($r.guia_usa.Substring(0,15))... fecha=$($r.fecha) precio=$($r.precio)" -ForegroundColor Cyan
}