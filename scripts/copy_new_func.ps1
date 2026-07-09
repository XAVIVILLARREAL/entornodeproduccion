$cmd = "docker cp scripts/new_img_func.py ebay_stealth_bot:/tmp/new_img_func.py"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 30
Write-Host "Copiado archivo de nueva función"
Write-Host $r.stdout