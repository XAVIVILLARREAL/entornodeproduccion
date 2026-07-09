$headers = @{"apikey"="eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImNvZGlnbyIsImlhdCI6MTY0OTEwMjgwMCwiZXhwIjoxOTY0Njc4ODAwfQ.L7m41usm4x7M5nJ3gkJHhnH1_B3Z-2azJ9K8vZvJGc"}
$uri = "https://codigo.xtremediagnostics.com/rest/v1/compras_ebay?select=orden_id,foto_recibo,foto_tracking&limit=5"
try {
    $r = Invoke-RestMethod -Uri $uri -Method GET -Headers $headers -TimeoutSec 30
    $r | ConvertTo-Json -Depth 5
} catch {
    Write-Host "ERROR: $_"
}