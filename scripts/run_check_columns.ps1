$b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes('scripts/check_new_columns.py'))
$b64 | Out-File 'scripts/check_new_columns.b64' -Encoding ASCII

$b64 = Get-Content 'scripts/check_new_columns.b64' -Raw
$b64 = $b64.Trim()
$cmd = "echo $($b64) | base64 -d > /project_root/check_new_columns.py"
$encoded = [System.Uri]::EscapeDataString($cmd)
$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encoded"

Write-Host "Uploading..."
$response = Invoke-WebRequest -Uri $uri -Method GET -Headers @{"X-API-Key" = "xtreme-god-v3-8f2d9a1b4c"} -UseBasicParsing
Write-Host "Upload: $($response.Content)"

Start-Sleep -Seconds 2

$cmd2 = "cd /project_root && python3 check_new_columns.py"
$encoded2 = [System.Uri]::EscapeDataString($cmd2)
$uri2 = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encoded2"
$response2 = Invoke-WebRequest -Uri $uri2 -Method GET -Headers @{"X-API-Key" = "xtreme-god-v3-8f2d9a1b4c"} -UseBasicParsing
Write-Host "Result: $($response2.Content)"