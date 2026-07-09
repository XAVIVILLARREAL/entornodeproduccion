# Deploy sync server (simpler approach)
$ep = "https://mcp-server.xtremediagnostics.com/shell/exec"
$ak = "xtreme-god-v3-8f2d9a1b4c"

function im {
    param([string]$c)
    $e = [System.Uri]::EscapeDataString($c)
    try { return (iwr "$($ep)?cmd=$e" -Headers @{"X-API-Key"=$ak} -UseBasicParsing -TimeoutSec 15).Content } catch { return "ERR" }
}

# Write the server script inline
Write-Output "=== UPLOADING VIA HEREDOC ==="

$python_code = @'
import os, json, sys, hashlib
from http.server import HTTPServer, BaseHTTPRequestHandler
from urllib.parse import urlparse, parse_qs

VS_DIR = "/vs-code-proyectos"

class SyncHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        path = urlparse(self.path).path
        if path == "/list":
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            result = []
            for root, dirs, files in os.walk(VS_DIR):
                for f in files:
                    fp = os.path.join(root, f)
                    rel = os.path.relpath(fp, VS_DIR)
                    st = os.stat(fp)
                    result.append({"path": rel.replace("\\", "/"), "size": st.st_size, "mtime": st.st_mtime})
            self.wfile.write(json.dumps(result).encode())
        elif path.startswith("/get"):
            params = parse_qs(urlparse(self.path).query)
            file_rel = params.get("file", [""])[0]
            filepath = os.path.join(VS_DIR, file_rel)
            if os.path.exists(filepath):
                with open(filepath, "rb") as f:
                    content = f.read()
                self.send_response(200)
                self.send_header("Content-Type", "application/octet-stream")
                self.end_headers()
                self.wfile.write(content)
            else:
                self.send_response(404)
                self.end_headers()
        else:
            self.send_response(200)
            self.end_headers()
            self.wfile.write(b"SYNC_SERVER_OK")
    def do_POST(self):
        path = urlparse(self.path).path
        if path.startswith("/put"):
            content_len = int(self.headers.get("Content-Length", 0))
            params = parse_qs(urlparse(self.path).query)
            file_rel = params.get("file", [""])[0]
            filepath = os.path.join(VS_DIR, file_rel)
            os.makedirs(os.path.dirname(filepath), exist_ok=True)
            data = self.rfile.read(content_len)
            with open(filepath, "wb") as f:
                f.write(data)
            self.send_response(200)
            self.end_headers()
            self.wfile.write(b"OK")
        else:
            self.send_response(404)
            self.end_headers()
    def log_message(self, format, *args):
        pass

port = 8765
print("SYNC_SERVER_STARTED:" + str(port))
server = HTTPServer(("0.0.0.0", port), SyncHandler)
server.serve_forever()
'@

# URL encode the python script and send to server
$b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($python_code))
$cmd = "python3 -c `"import base64; d=base64.b64decode('$b64').decode(); f=open('/opt/sync/sync_server.py','w'); f.write(d); f.close(); print('UPLOADED:'+str(len(d))+'bytes')`""

# Execute the upload command
$upload = im $cmd
Write-Output "Upload: $upload"

# Start the server
Write-Output "`n=== STARTING SERVER ==="
$start = im "pkill -f sync_server.py 2>/dev/null; sleep 1; nohup python3 /opt/sync/sync_server.py > /tmp/sync_server.log 2>&1 & sleep 3; cat /tmp/sync_server.log | head -2; ss -tlnp | grep 8765 || echo NOT_OPEN"
Write-Output $start

Write-Output "DONE"
