$bytes = [System.IO.File]::ReadAllBytes("c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/inj.py")
$base64 = [Convert]::ToBase64String($bytes)

# Save base64 to a temp file
$base64 | Out-File -FilePath "c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/inj_b64.txt" -NoNewline

Write-Host "Base64 length: $($base64.Length)"
Write-Host "First 50 chars: $($base64.Substring(0, [Math]::Min(50, $base64.Length)))"