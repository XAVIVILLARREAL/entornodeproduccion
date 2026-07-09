$content = Get-Content -Path 'scripts/ebay_stealth_fixed.py' -Raw
$lines = $content -split "`n"
$fixed = ($lines | ForEach-Object { $_.TrimStart() }) -join "`n"
[System.IO.File]::WriteAllText("scripts/ebay_stealth_fixed.py", $fixed, [System.Text.Encoding]::UTF8)
Write-Host "Fixed local file - removed leading whitespace from $($lines.Count) lines"