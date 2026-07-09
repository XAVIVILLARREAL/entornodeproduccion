# Upload base64 to container and decode
$b64 = Get-Content "scripts/ebay_playwright_b64.txt" -Raw

# First, upload base64 to container
$cmd = "sh -c 'cat > /tmp/b64.txt << ENDOFB64`n" + $b64 + "`nENDOF'"
$encoded = [System.Uri]::EscapeDataString($cmd)

$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encoded"

Write-Host "Step 1: Uploading base64 to container..."

try {
    $response = Invoke-WebRequest -Uri $uri -Method GET -Headers @{
        "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c"
    } -UseBasicParsing
    
    Write-Host "Upload result: $($response.Content)"
} catch {
    Write-Host "Upload error: $($_.Exception.Message)"
}

# Then decode and save
Start-Sleep -Seconds 2

$cmd2 = "docker exec ebay_stealth_bot sh -c 'cat /tmp/b64.txt | tr -d `"`n`" | base64 -d > /app/ebay_playwright_scraper.py'"
$encoded2 = [System.Uri]::EscapeDataString($cmd2)
$uri2 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encoded2"

Write-Host "Step 2: Decoding base64..."

try {
    $response2 = Invoke-WebRequest -Uri $uri2 -Method GET -Headers @{
        "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c"
    } -UseBasicParsing
    
    Write-Host "Decode result: $($response2.Content)"
} catch {
    Write-Host "Decode error: $($_.Exception.Message)"
}

# Verify
Start-Sleep -Seconds 2

$cmd3 = "docker exec ebay_stealth_bot ls -la /app/"
$encoded3 = [System.Uri]::EscapeDataString($cmd3)
$uri3 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encoded3"

Write-Host "Step 3: Verifying..."

try {
    $response3 = Invoke-WebRequest -Uri $uri3 -Method GET -Headers @{
        "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c"
    } -UseBasicParsing
    
    Write-Host "Files: $($response3.Content)"
} catch {
    Write-Host "Verify error: $($_.Exception.Message)"
}