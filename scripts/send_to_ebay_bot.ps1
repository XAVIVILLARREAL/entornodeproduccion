# Deploy script to ebay_stealth_bot container

# Read base64 content
$b64 = Get-Content "scripts/ebay_playwright_b64.txt" -Raw

# URL encode the command
$cmd = "echo $b64 | base64 -d > /app/ebay_playwright_scraper.py"
$encoded = [System.Uri]::EscapeDataString($cmd)

$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encoded"

Write-Host "Sending script to ebay_stealth_bot container..."

try {
    $response = Invoke-WebRequest -Uri $uri -Method GET -Headers @{
        "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c"
    } -UseBasicParsing
    
    Write-Host "Result: $($response.Content)"
} catch {
    Write-Host "Error: $($_.Exception.Message)"
}