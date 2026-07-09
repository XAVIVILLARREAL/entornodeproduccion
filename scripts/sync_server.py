#!/usr/bin/env python3
# Sync server - runs on server, serves /vs-code-proyectos over HTTP API
# Accessed through Cloudflare Tunnel

import os, json, sys, base64, hashlib, time
from http.server import HTTPServer, BaseHTTPRequestHandler
from urllib.parse import urlparse, parse_qs

VS_DIR = '/vs-code-proyectos'

class SyncHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        path = urlparse(self.path).path
        
        if path == '/list':
            self.send_response(200)
            self.send_header('Content-Type', 'application/json')
            self.end_headers()
            result = []
            for root, dirs, files in os.walk(VS_DIR):
                for f in files:
                    fp = os.path.join(root, f)
                    rel = os.path.relpath(fp, VS_DIR)
                    st = os.stat(fp)
                    result.append({
                        'path': rel.replace('\\', '/'),
                        'size': st.st_size,
                        'mtime': st.st_mtime
                    })
            self.wfile.write(json.dumps(result).encode())
        
        elif path == '/get':
            params = parse_qs(urlparse(self.path).query)
            file_rel = params.get('file', [''])[0]
            filepath = os.path.join(VS_DIR, file_rel)
            if os.path.exists(filepath) and os.path.isfile(filepath):
                with open(filepath, 'rb') as f:
                    content = f.read()
                self.send_response(200)
                self.send_header('Content-Type', 'application/octet-stream')
                self.send_header('Content-Length', str(len(content)))
                self.end_headers()
                self.wfile.write(content)
            else:
                self.send_response(404)
                self.end_headers()
        
        elif path == '/hash':
            params = parse_qs(urlparse(self.path).query)
            file_rel = params.get('file', [''])[0]
            filepath = os.path.join(VS_DIR, file_rel)
            if os.path.exists(filepath) and os.path.isfile(filepath):
                with open(filepath, 'rb') as f:
                    h = hashlib.sha256(f.read()).hexdigest()
                self.send_response(200)
                self.send_header('Content-Type', 'text/plain')
                self.end_headers()
                self.wfile.write(h.encode())
            else:
                self.send_response(404)
                self.end_headers()
        
        else:
            self.send_response(200)
            self.send_header('Content-Type', 'text/plain')
            self.end_headers()
            self.wfile.write(b'Sync Server v1.0')
    
    def do_POST(self):
        path = urlparse(self.path).path
        if path == '/put':
            content_len = int(self.headers.get('Content-Length', 0))
            params = parse_qs(urlparse(self.path).query)
            file_rel = params.get('file', [''])[0]
            filepath = os.path.join(VS_DIR, file_rel)
            os.makedirs(os.path.dirname(filepath), exist_ok=True)
            data = self.rfile.read(content_len)
            with open(filepath, 'wb') as f:
                f.write(data)
            self.send_response(200)
            self.send_header('Content-Type', 'text/plain')
            self.end_headers()
            self.wfile.write(b'OK')
        else:
            self.send_response(404)
            self.end_headers()
    
    def do_DELETE(self):
        params = parse_qs(urlparse(self.path).query)
        file_rel = params.get('file', [''])[0]
        filepath = os.path.join(VS_DIR, file_rel)
        if os.path.exists(filepath):
            os.remove(filepath)
            self.send_response(200)
        else:
            self.send_response(404)
        self.send_header('Content-Type', 'text/plain')
        self.end_headers()
    
    def log_message(self, format, *args):
        pass  # Silent

if __name__ == '__main__':
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
    server = HTTPServer(('0.0.0.0', port), SyncHandler)
    print(f'Sync server running on port {port}', flush=True)
    sys.stdout.flush()
    server.serve_forever()
