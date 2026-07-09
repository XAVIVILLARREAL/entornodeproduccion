$cmd = "docker exec ebay_stealth_bot sed -i 's/        # SELENIUM TEST\n        driver.get(img_url)\n        //g' /app/ebay_stealth_scraper.py"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Revert status:"
Write-Host $r.stdout