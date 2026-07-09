$headers = @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'}

# 1. Ver estado del contenedor
$cmd = [System.Uri]::EscapeDataString("docker ps --filter name=ebay --format '{{.Names}}\t{{.Status}}'")
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$cmd"
$response = Invoke-RestMethod -Uri $uri -Headers $headers
Write-Output "=== ESTADO CONTENEDOR ==="
Write-Output $response.stdout

# 2. Ver archivo corriendo actualmente (primeros 30 lines)
$cmd = [System.Uri]::EscapeDataString("docker exec ebay_stealth_bot head -30 /app/ebay_api_scraper.py")
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$cmd"
$response = Invoke-RestMethod -Uri $uri -Headers $headers
Write-Output "=== ARCHIVO ACTUAL ==="
Write-Output $response.stdout

# 3. Verificar chromedriver y chrome
$cmd = [System.Uri]::EscapeDataString("docker exec ebay_stealth_bot which chromedriver 2>/dev/null || echo 'no encontrado'")
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$cmd"
$response = Invoke-RestMethod -Uri $uri -Headers $headers
Write-Output "=== CHROMEDRIVER ==="
Write-Output $response.stdout

$cmd = [System.Uri]::EscapeDataString("docker exec ebay_stealth_bot ls /usr/bin/chrom* 2>/dev/null || echo 'chrome no encontrado'")
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$cmd"
$response = Invoke-RestMethod -Uri $uri -Headers $headers
Write-Output "=== CHROME EN /usr/bin ==="
Write-Output $response.stdout

$cmd = [System.Uri]::EscapeDataString("docker exec ebay_stealth_bot python3 -c 'import undetected_chromedriver as uc; print(uc.__file__)'")
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$cmd"
$response = Invoke-RestMethod -Uri $uri -Headers $headers
Write-Output "=== UNDETECTED_CHROMEDRIVER ==="
Write-Output $response.stdout