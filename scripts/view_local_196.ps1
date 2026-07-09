$lines = Get-Content -Path 'scripts/ebay_stealth_scraper.py'
for($i=193;$i -lt 202;$i++) {
    Write-Host "$($i+1): $($lines[$i])"
}