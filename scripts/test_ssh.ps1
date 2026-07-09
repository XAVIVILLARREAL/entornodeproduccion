# Run SSH test through Cloudflare tunnel
# Starts proxy, tests SSH, reports result

$cf = "C:\Users\javir\.local\bin\cloudflared.exe"
$ssh = "C:\Windows\System32\OpenSSH\ssh.exe"

Write-Output "=== STARTING CLOUDFLARE TCP PROXY ==="
$p = Start-Process -PassThru -NoNewWindow -FilePath $cf -ArgumentList @(
    "access", "tcp",
    "--hostname", "mutagen.xtremediagnostics.com",
    "--url", "localhost:2222",
    "--destination", "localhost:22",
    "--service-token-id", "5ca7d1c8-37f0-4630-9111-a3789e709ee2",
    "--service-token-secret", "efa1a50bc67c495f7b034d4a7b85060654217ef56dcd1016ab5cbe172912be6a"
)
Start-Sleep 3

Write-Output "=== TESTING SSH CONNECTION ==="
$result = & $ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 -i C:\Users\javir\.ssh\id_rsa root@localhost -p 2222 "echo SSH_TUNNEL_OK"
Write-Output "SSH_EXIT_CODE: $LASTEXITCODE"
if ($LASTEXITCODE -eq 0) {
    Write-Output "SUCCESS: SSH through Cloudflare Tunnel works!"
} else {
    Write-Output "FAILED: SSH error, checking logs..."
}

Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
