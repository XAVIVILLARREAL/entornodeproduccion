# Modo Dios - Ejecutar comandos en el servidor remoto
$apiUrl = "https://mcp-server.xtremediagnostics.com/shell/exec"
$apiKey = "xtreme-god-v3-8f2d9a1b4c"

Write-Host "=== MODO DIOS - Conectando al servidor ==="

# Comando 1: Ver contenedores Docker
Write-Host "`n[1] Verificando contenedores Docker..."
$body = @{
    command = "docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Image}}'"
} | ConvertTo-Json
$bytes = [System.Text.Encoding]::UTF8.GetBytes($body)

try {
    $response = Invoke-RestMethod -Uri $apiUrl -Method POST -Headers @{
        "X-API-Key" = $apiKey
        "Content-Type" = "application/json"
    } -Body $bytes
    
    Write-Host "Contenedores:"
    Write-Host $response
} catch {
    Write-Host "Error: $($_.Exception.Message)"
}

# Comando 2: Verificar MinIO
Write-Host "`n[2] Verificando MinIO..."
$body = @{
    command = "mc alias list 2>/dev/null || echo 'mc no instalado'"
} | ConvertTo-Json
$bytes = [System.Text.Encoding]::UTF8.GetBytes($body)

try {
    $response = Invoke-RestMethod -Uri $apiUrl -Method POST -Headers @{
        "X-API-Key" = $apiKey
        "Content-Type" = "application/json"
    } -Body $bytes
    
    Write-Host "MinIO status:"
    Write-Host $response
} catch {
    Write-Host "Error: $($_.Exception.Message)"
}

# Comando 3: Verificar bucket cotizaciones-xtreme
Write-Host "`n[3] Verificando bucket cotizaciones-xtreme..."
$body = @{
    command = "mc ls erp/cotizaciones-xtreme/ 2>/dev/null | head -5 || echo 'Bucket no encontrado'"
} | ConvertTo-Json
$bytes = [System.Text.Encoding]::UTF8.GetBytes($body)

try {
    $response = Invoke-RestMethod -Uri $apiUrl -Method POST -Headers @{
        "X-API-Key" = $apiKey
        "Content-Type" = "application/json"
    } -Body $bytes
    
    Write-Host "Bucket cotizaciones-xtreme:"
    Write-Host $response
} catch {
    Write-Host "Error: $($_.Exception.Message)"
}

Write-Host "`n=== Fin Modo Dios ==="