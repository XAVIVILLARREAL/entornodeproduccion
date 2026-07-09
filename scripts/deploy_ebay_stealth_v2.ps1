# NEXUS ERP - Deploy eBay Stealth Scraper v2
# Método directo sin encoding especial

$Content = Get-Content "scripts/ebay_stealth_scraper.py" -Raw

# Escapar caracteres especiales para JSON
$escaped = $Content -replace '\\', '\\\\' -replace '"', '\"' -replace "`n", '\n' -replace "`r", '\r' -replace "`t", '\t'

# Crear JSON payload
$body = @"
{"cmd": "cat > /datos/ebay_stealth/ebay_stealth_scraper.py << 'ENDOFFILE'\n$Content\nENDOFFILE"}
"@

$headers = @{
    "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c"
    "Content-Type" = "application/json"
}

$uri = "https://mcp-server.xtremediagnostics.com/shell/exec"

try {
    $response = Invoke-RestMethod -Uri $uri -Method POST -Body $body -Headers $headers -ContentType "application/json" -UseBasicParsing
    Write-Host "Resultado: $($response | ConvertTo-Json -Depth 10)"
} catch {
    # Fallback: usar GET con cmd encoding
    $cmd = "cat > /datos/ebay_stealth/ebay_stealth_scraper.py << 'ENDOFFILE'`n" + $Content.Replace("`n", "`n").Replace("`", "``") + "`nENDOFFILE"
    $encoded = [System.Uri]::EscapeDataString($cmd)
    $uri2 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encoded"
    $response2 = Invoke-WebRequest -Uri $uri2 -Method GET -Headers @{ "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c" } -UseBasicParsing
    Write-Host "Resultado: $($response2.Content)"
}