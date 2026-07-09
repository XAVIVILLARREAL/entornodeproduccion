$content = Get-Content -Path 'scripts/ebay_stealth_scraper.py' -Raw -Encoding UTF8
$bytes = [System.Text.Encoding]::UTF8.GetBytes($content)
$encoded = [System.Convert]::ToBase64String($bytes)
$cmd = "python3 -c `"import base64; open('/app/ebay_stealth_scraper.py','wb').write(base64.b64decode('$encoded'))`""
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 90
Write-Host $r.stdout