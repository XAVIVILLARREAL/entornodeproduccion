$headers = @{ "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c" }

# Leer el SQL
$sqlContent = Get-Content -Path "c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/create_cotizaciones_policies.sql" -Raw

# Reemplazar saltos de línea para enviar como una sola línea
$sqlEncoded = [System.Uri]::EscapeDataString($sqlContent)

$url = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20supabase-full-db-motor%20psql%20-U%20postgres%20-d%20postgres%20-c%20%22$sqlEncoded%22"

Write-Host "Ejecutando SQL en la base de datos..." -ForegroundColor Cyan
$result = Invoke-WebRequest -Uri $url -Headers $headers -UseBasicParsing

Write-Host "=== RESULTADO ===" -ForegroundColor Green
Write-Host $result.Content