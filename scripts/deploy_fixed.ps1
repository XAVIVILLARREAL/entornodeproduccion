# Deploy ebay_playwright_fixed.py to ebay_stealth_bot container

$b64 = Get-Content "scripts/fixed.b64" -Raw

$cmd = "echo $b64 | base64 -d > /app/ebay_playwright_scraper.py && echo 'File copied OK'"
$encoded = [System.Uri]::EscapeDataString($cmd)
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encoded"

Write-Host "Deploying fixed scraper..."

try {
    $response = Invoke-WebRequest -Uri $uri -Method GET -Headers @{
        "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c"
    } -UseBasicParsing
    Write-Host "Result: $($response.Content)"
} catch {
    Write-Host "Error: $($_.Exception.Message)"
}
