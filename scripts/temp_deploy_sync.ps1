# Deploy sync server to server via MCP API
$ep = "https://mcp-server.xtremediagnostics.com/shell/exec"
$ak = "xtreme-god-v3-8f2d9a1b4c"

function im {
    param([string]$c)
    $e = [System.Uri]::EscapeDataString($c)
    try { return (iwr "$($ep)?cmd=$e" -Headers @{"X-API-Key"=$ak} -UseBasicParsing -TimeoutSec 15).Content } catch { return "ERR" }
}

# Upload sync_server.py via base64
Write-Output "=== UPLOADING SYNC SERVER ==="
$script = Get-Content C:\Users\javir\vs-code-proyectos\ERP-BEFORE-AI\scripts\sync_server.py -Raw
$b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($script))

$upload = im "echo 'SYNC_UPLOAD' && python3 -c \"
import base64, os
data = base64.b64decode('$b64')
os.makedirs('/opt/sync', exist_ok=True)
with open('/opt/sync/sync_server.py', 'w') as f:
    f.write(data.decode())
print('WRITTEN', os.path.getsize('/opt/sync/sync_server.py'), 'bytes')
\""
Write-Output $upload

# Start the server
Write-Output "`n=== STARTING SYNC SERVER ==="
$start = im "pkill -f sync_server.py 2>/dev/null; sleep 1; nohup python3 /opt/sync/sync_server.py 8765 > /tmp/sync_server.log 2>&1 & sleep 3; echo 'STARTED'; ss -tlnp | grep 8765 || echo 'PORT_NOT_OPEN'"
Write-Output $start

Write-Output "DONE"
