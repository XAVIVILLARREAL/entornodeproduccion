$b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes("$PSScriptRoot\ebay_api_scraper.py"))
$cmd = "docker exec ebay_stealth_bot sh -c `"echo $b64 | base64 -d > /app/ebay_api_scraper.py && python3 /app/ebay_api_scraper.py`""
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host $r.stdout