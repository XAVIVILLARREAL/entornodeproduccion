$base64 = Get-Content "c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/simple_b64.txt" -Raw

$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=echo%20%27' + $base64 + '%27%20%7C%20base64%20-d%20%3E%20%2Ftmp%2Fsimple.py'
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Decode result:"
Write-Host $r.stdout