$cmd = 'docker exec ebay_stealth_bot bash -c "cat /tmp/part1.txt | tr -d "\`" | base64 -d > /app/ebay_stealth_scraper_v4.py && wc -l /app/ebay_stealth_scraper_v4.py && head -5 /app/ebay_stealth_scraper_v4.py"'
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host $r.stdout