# Script Python para subir archivos a MinIO con firma AWS4
import hashlib
import hmac
import datetime
import os
import sys
import urllib.request
import urllib.error

# Credenciales
ACCESS_KEY = 'admin'
SECRET_KEY = 'Produccion1520-'
BUCKET = 'cotizaciones-xtreme'
PREFIX = 'dossier'
ENDPOINT = 'https://s3.xtremediagnostics.com'

def sign_key(key, msg):
    return hmac.new(key, msg.encode('utf-8'), hashlib.sha256).digest()

def upload_file(file_path):
    """Sube archivo a MinIO usando firma AWS4"""
    object_name = os.path.basename(file_path)
    
    # Leer archivo
    with open(file_path, 'rb') as f:
        data = f.read()
    
    # Content type basado en extensión
    ext = os.path.splitext(file_path)[1].lower()
    content_types = {
        '.png': 'image/png',
        '.jpg': 'image/jpeg',
        '.jpeg': 'image/jpeg',
        '.gif': 'image/gif',
        '.webp': 'image/webp'
    }
    content_type = content_types.get(ext, 'application/octet-stream')
    
    # Fechas
    t = datetime.datetime.utcnow()
    amz_date = t.strftime('%Y%m%dT%H%M%SZ')
    date_stamp = t.strftime('%Y%m%d')
    
    # Payload hash
    payload_hash = hashlib.sha256(data).hexdigest()
    
    # Host
    host = 's3.xtremediagnostics.com'
    
    # Canonical URI
    canonical_uri = f'/{BUCKET}/{PREFIX}/{object_name}'
    
    # Headers requeridos
    headers = {
        'host': host,
        'x-amz-content-sha256': payload_hash,
        'x-amz-date': amz_date,
        'content-type': content_type
    }
    
    # Canonical headers (ordenados)
    canonical_headers = '\n'.join([f'{k}:{v}' for k, v in sorted(headers.items())]) + '\n'
    signed_headers = ';'.join(sorted(headers.keys()))
    
    # Canonical request
    method = 'PUT'
    canonical_querystring = ''
    canonical_request = f'{method}\n{canonical_uri}\n{canonical_querystring}\n{canonical_headers}\n{signed_headers}\n{payload_hash}'
    
    # Credential scope
    credential_scope = f'{date_stamp}/us-east-1/s3/aws4_request'
    
    # String to sign
    algorithm = 'AWS4-HMAC-SHA256'
    hashed_canonical = hashlib.sha256(canonical_request.encode('utf-8')).hexdigest()
    string_to_sign = f'{algorithm}\n{amz_date}\n{credential_scope}\n{hashed_canonical}'
    
    # Calcular firma
    kSecret = f'AWS4{SECRET_KEY}'.encode('utf-8')
    kDate = sign_key(kSecret, date_stamp)
    kRegion = sign_key(kDate, 'us-east-1')
    kService = sign_key(kRegion, 's3')
    kSigning = sign_key(kService, 'aws4_request')
    signature = hmac.new(kSigning, string_to_sign.encode('utf-8'), hashlib.sha256).hexdigest()
    
    # Authorization header
    authorization_header = f'{algorithm} Credential={ACCESS_KEY}/{credential_scope}, SignedHeaders={signed_headers}, Signature={signature}'
    
    # URL
    url = f'{ENDPOINT}{canonical_uri}'
    
    # Request headers
    request_headers = {
        'Content-Type': content_type,
        'x-amz-content-sha256': payload_hash,
        'x-amz-date': amz_date,
        'Authorization': authorization_header
    }
    
    # Crear request
    req = urllib.request.Request(url, data=data, method='PUT', headers=request_headers)
    
    try:
        with urllib.request.urlopen(req, timeout=60) as response:
            print(f'OK - {object_name} - Status: {response.status}')
            return True
    except urllib.error.HTTPError as e:
        body = e.read().decode('utf-8') if e.fp else ''
        print(f'ERROR - {object_name}: {e.code} {e.reason}')
        print(f'  Body: {body[:200]}')
        return False
    except Exception as e:
        print(f'ERROR - {object_name}: {e}')
        return False

# Archivos a subir
tmp_dir = r'C:\tmp\filedn_images'
files = [
    'logo-sin-fondo.png',
    '3-4-copia.jpg',
    'collage-1.png',
    'collage-2.png',
    'collage-3.png',
    'portada-face.png'
]

print('=== SUBIENDO A MINIO (FIRMA AWS4) ===')
for f in files:
    file_path = os.path.join(tmp_dir, f)
    if os.path.exists(file_path):
        size = os.path.getsize(file_path)
        print(f'Subiendo: {f} ({size} bytes)')
        upload_file(file_path)
    else:
        print(f'NO ENCONTRADO: {file_path}')