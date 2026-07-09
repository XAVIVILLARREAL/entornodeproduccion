$ErrorActionPreference = "Continue"
$b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes("$PSScriptRoot\ebay_stealth_scraper.py"))

$cmd = "docker exec ebay_stealth_bot sh -c `"echo $b64 | base64 -d > /app/ebay_stealth_scraper.py && echo 'Deployed OK'`""
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)

Write-Host "Desplegando ebay_stealth_scraper.py..."
$response = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'}

if ($response.code -eq 0) {
    Write-Host "✅ Despliegue exitoso"
    Write-Host "Ejecutando bot..."
    
    # Ejecutar el scraper
    $cmd2 = "docker exec ebay_stealth_bot python3 /app/ebay_stealth_scraper.py --once 2>&1 | tail -100"
    $uri2 = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd2)
    Start-Sleep -Seconds 3
    $response2 = Invoke-RestMethod -Uri $uri2 -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 300
    
    Write-Host "=== RESULTADO ==="
    Write-Host $response2.stdout
    if ($response2.stderr) { Write-Host "ERROR: $($response2.stderr)" }
} else {
    Write-Host "❌ Error en despliegue: $($response.stderr)"
}