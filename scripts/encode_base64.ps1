$content = Get-Content -Path "c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/ebay_fixed_v4.py" -Raw -Encoding UTF8
$bytes = [System.Text.Encoding]::UTF8.GetBytes($content)
$base64 = [Convert]::ToBase64String($bytes)
$base64 | Out-File -FilePath "c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/ebay_v4.b64" -Encoding UTF8
Write-Host "Base64 encoded, length: $($base64.Length)"