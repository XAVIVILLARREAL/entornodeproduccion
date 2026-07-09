$lines = Get-Content -Path 'scripts/ebay_stealth_fixed.py'
for($i=190;$i -lt 205;$i++) {
    Write-Host "$($i+1): $($lines[$i])"
}