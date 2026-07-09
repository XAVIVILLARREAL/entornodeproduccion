$b64 = Get-Content "scripts/fixed_trimmed.b64" -Raw
$b64 = $b64.Trim()
$cmd = "echo $($b64) | base64 -d > /project_root/ebay_playwright_scraper.py"
$encoded = [System.Uri]::EscapeDataString($cmd)
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encoded"

Write-Host "Uploading fixed scraper to /project_root/..."

try {
    $response = Invoke-WebRequest -Uri $uri -Method GET -Headers @{
        "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c"
    } -UseBasicParsing
    Write-Host "Result: $($response.Content)"
} catch {
    Write-Host "Error: $($_.Exception.Message)"
}
