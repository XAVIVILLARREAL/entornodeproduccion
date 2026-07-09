$b64 = Get-Content -Path "C:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/apply_patch.b64" -Raw
$cmd = "echo '$b64' | base64 -d > /tmp/apply_patch.py && docker exec ebay_stealth_bot bash -c 'cat /tmp/apply_patch.py | base64 -d > /tmp/apply_patch2.py'"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host $r.stdout