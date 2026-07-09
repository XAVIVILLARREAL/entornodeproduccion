$ErrorActionPreference = "Continue"
$b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes("$PSScriptRoot\verify_modo_dios.py"))
$b64 | Out-File "$PSScriptRoot\verify_modo_dios.b64" -Encoding ASCII

$cmd = "docker exec ebay_stealth_bot bash -c `"echo $($b64) | base64 -d > /tmp/verify_modo_dios.py && python3 /tmp/verify_modo_dios.py 2>&1`""
$processInfo = New-Object System.Diagnostics.ProcessStartInfo
$processInfo.FileName = "cmd.exe"
$processInfo.Arguments = "/c $cmd"
$processInfo.RedirectStandardOutput = $true
$processInfo.RedirectStandardError = $true
$processInfo.UseShellExecute = $false
$process = New-Object System.Diagnostics.Process
$process.StartInfo = $processInfo
$process.Start() | Out-Null
$stdout = $process.StandardOutput.ReadToEnd()
$stderr = $process.StandardError.ReadToEnd()
$process.WaitForExit()
Write-Host $stdout
if ($stderr) { Write-Host "STDERR: $stderr" }