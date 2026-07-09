# Send base64 using echo command
$b64 = Get-Content "scripts/ebay_playwright_b64.txt" -Raw

# Clean the base64 (remove line breaks)
$b64_clean = $b64 -replace '\s+', ''

$cmd = "docker exec ebay_stealth_bot sh -c 'echo " + $b64_clean + " | base64 -d > /app/ebay_playwright_scraper.py'"
$encoded = [System.Uri]::EscapeDataString($cmd)

$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encoded"

Write-Host "Sending base64 to container..."

try {
    $response = Invoke-WebRequest -Uri $uri -Method GET -Headers @{
        "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c"
    } -UseBasicParsing
    
    Write-Host "Result: $($response.Content)"
} catch {
    Write-Host "Error: $($_.Exception.Message)"
}

# Verify
Start-Sleep -Seconds 2

$verifyCmd = "docker exec ebay_stealth_bot wc -l /app/ebay_playwright_scraper.py"
$encodedVerify = [System.Uri]::EscapeDataString($verifyCmd)
$uriVerify = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedVerify"

Write-Host "Verifying..."

try {
    $responseVerify = Invoke-WebRequest -Uri $uriVerify -Method GET -Headers @{
        "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c"
    } -UseBasicParsing
    
    Write-Host "Lines: $($responseVerify.Content)"
} catch {
    Write-Host "Verify error: $($_.Exception.Message)"
}