$content = Get-Content -Path 'scripts/ebay_stealth_b64.txt' -Raw
$bytes = [System.Convert]::FromBase64String($content)
$decoded = [System.Text.Encoding]::UTF8.GetString($bytes)
Write-Host "First 200 chars:"
Write-Host $decoded.Substring(0, 200)