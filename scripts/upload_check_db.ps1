$b64 = Get-Content "scripts/check_db.b64" -Raw
$b64 = $b64.Trim()
$cmd = "echo $($b64) | base64 -d > /project_root/check_db.py"
$encoded = [System.Uri]::EscapeDataString($cmd)
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encoded"

Write-Host "Uploading check_db.py..."
$response = Invoke-WebRequest -Uri $uri -Method GET -Headers @{"X-API-Key" = "xtreme-god-v3-8f2d9a1b4c"} -UseBasicParsing
Write-Host "Upload: $($response.Content)"

Start-Sleep -Seconds 2

$cmd2 = "cd /project_root && python3 check_db.py"
$encoded2 = [System.Uri]::EscapeDataString($cmd2)
$uri2 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encoded2"
$response2 = Invoke-WebRequest -Uri $uri2 -Method GET -Headers @{"X-API-Key" = "xtreme-god-v3-8f2d9a1b4c"} -UseBasicParsing
Write-Host "Result: $($response2.Content)"
