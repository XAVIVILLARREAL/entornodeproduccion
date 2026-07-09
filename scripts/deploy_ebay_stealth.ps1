# NEXUS ERP - Deploy eBay Stealth Scraper
# Script para enviar el script Python al servidor via Modo Dios

$B64 = Get-Content "scripts/ebay_stealth_b64.txt" -Raw

# Enviar al servidor via curl
$curl_cmd = "echo $($B64) | base64 -d > /datos/ebay_stealth/ebay_stealth_scraper.py"
$encoded_cmd = [System.Web.HttpUtility]::UrlEncode($curl_cmd)

$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encoded_cmd"

$headers = @{
    "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c"
}

Write-Host "Enviando script al servidor..."
$response = Invoke-WebRequest -Uri $uri -Method GET -Headers $headers -UseBasicParsing

if ($response.StatusCode -eq 200) {
    Write-Host "Script enviado exitosamente"
    Write-Host $response.Content
} else {
    Write-Host "Error: $($response.StatusCode)"
    Write-Host $response.Content
}