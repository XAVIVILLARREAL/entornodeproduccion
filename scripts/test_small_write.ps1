$base64 = Get-Content "c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/test_small_b64.txt" -Raw
$cmd = "printf '%s' '" + $base64 + "' | base64 -d > /tmp/test_small.txt"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Write:"
Write-Host $r.stdout