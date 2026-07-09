$cmd = "docker exec ebay_stealth_bot sed -i '/# SELENIUM TEST/d' /app/ebay_stealth_scraper.py && docker exec ebay_stealth_bot sed -i '/driver.get(img_url)/{N;s/\n.*//}' /app/ebay_stealth_scraper.py"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Remove:"
Write-Host $r.stdout