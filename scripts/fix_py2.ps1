$content = Get-Content -Path 'scripts/container_b64.txt' -Raw
$decoded = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($content))
$decoded | Out-File -FilePath 'scripts/decoded_check.txt' -Encoding UTF8
Write-Host "Decoded length:" $decoded.Length
Write-Host "First 500 chars:"
Write-Host $decoded.Substring(0, [Math]::Min(500, $decoded.Length))