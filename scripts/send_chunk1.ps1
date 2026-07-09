$b64 = (Get-Content -Path "C:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/ebay_v4.b64" -Raw).Trim()
$len = $b64.Length
$chunk1 = $b64.Substring(0, [Math]::Min(9000, $len))
$cmd = "echo '$chunk1' > /tmp/part1.txt"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Part1 ($($chunk1.Length) chars): $($r | ConvertTo-Json -Compress)"