# Verificar compras_ebay2 via API REST
$headers = @{
    'apikey' = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A'
    'Authorization' = 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A'
}

$r = Invoke-RestMethod -Uri 'https://full-supabase.xtremediagnostics.com/rest/v1/compras_ebay2?select=count=eq.1,imagen_producto_url&imagen_producto_url=not.is.null' -Method GET -Headers $headers -TimeoutSec 30
Write-Host $r