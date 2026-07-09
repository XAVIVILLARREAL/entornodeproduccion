$b64 = (Get-Content -Path "C:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/ebay_v4.b64" -Raw).Trim()
$chunk3 = $b64.Substring(18000, [Math]::Min(2000, $b64.Length - 18000))
$cmd = "echo '$chunk3' >> /tmp/part1.txt"
$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [System.Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key' = 'xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Part3 ($($chunk3.Length) chars): $($r | ConvertTo-Json -Compress)"