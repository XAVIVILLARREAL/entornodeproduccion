$content = [System.IO.File]::ReadAllText("scripts/ebay_stealth_scraper.py")
$encoded = [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($content))
$decodedCmd = "echo '$encoded' | base64 -d > /app/ebay_stealth_scraper.py"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($decodedCmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Upload result:"
Write-Host $r.stdout