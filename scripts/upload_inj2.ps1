$bytes = [System.IO.File]::ReadAllBytes("c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/inj.py")
$base64 = [Convert]::ToBase64String($bytes)

$cmd1 = "echo '$base64' > /tmp/inj_b64.txt"
$uri1 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [Uri]::EscapeDataString($cmd1)
$r1 = Invoke-RestMethod -Uri $uri1 -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Step 1:"
Write-Host $r1.stdout

$cmd2 = "docker exec ebay_stealth_bot bash -c 'cat /tmp/inj_b64.txt | base64 -d > /tmp/inj.py'"
$uri2 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [Uri]::EscapeDataString($cmd2)
$r2 = Invoke-RestMethod -Uri $uri2 -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Step 2:"
Write-Host $r2.stdout