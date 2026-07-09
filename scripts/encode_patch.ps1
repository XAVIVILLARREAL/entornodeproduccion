$content = Get-Content -Path "C:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/apply_patch.py" -Raw -Encoding UTF8
$bytes = [System.Text.Encoding]::UTF8.GetBytes($content)
$base64 = [Convert]::ToBase64String($bytes)
$base64 | Out-File -FilePath "C:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/apply_patch.b64" -Encoding UTF8
Write-Host "Encoded: $($base64.Length) chars"