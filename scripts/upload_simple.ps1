$bytes = [System.IO.File]::ReadAllBytes("c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/simple.py")
$base64 = [Convert]::ToBase64String($bytes)
$base64 | Out-File -FilePath "c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/simple_b64.txt" -NoNewline
Write-Host "Base64 length: $($base64.Length)"