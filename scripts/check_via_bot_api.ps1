$headers = @{"apikey"="eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"}
$uri = "https://full-supabase.xtremediagnostics.com/rest/v1/compras_ebay?select=orden_id,foto_recibo,foto_tracking&limit=5"
try {
    $r = Invoke-RestMethod -Uri $uri -Method GET -Headers $headers -TimeoutSec 30
    $r | ConvertTo-Json -Depth 5
} catch {
    Write-Host "ERROR: $_"
}