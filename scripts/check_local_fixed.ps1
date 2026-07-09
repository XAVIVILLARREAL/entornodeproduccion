$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=docker%20exec%20ebay_stealth_bot%20sed%20-n%20%27194%2C198p%27%20/app/ebay_stealth_scraper.py'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Container lines 194-198:"
Write-Host $r.stdout
Write-Host "---"
Write-Host "Local fixed file lines 194-198:"
$local = Get-Content -Path 'scripts/ebay_stealth_fixed.py'
for($i=193;$i -lt 198;$i++) {
    Write-Host "$($i+1): $($local[$i])"
}