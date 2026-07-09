$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=cat%20/app/ebay_stealth_scraper.py%20%7C%20python3%20-c%20%22import%20sys,base64%3Bopen(%27/app/ebay_stealth_scraper.py%27,%27wb%27).write(base64.b64decode(sys.stdin.read()))%22%20%26%26%20echo%20OK'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host $r.stdout