import hashlib
import hmac
import datetime
import os
import urllib.request

# Credenciales MinIO (usando URL pública)
ACCESS_KEY = 'admin'
SECRET_KEY = 'Produccion1520-'
BUCKET = 'cotizaciones-xtreme'
PREFIX = 'dossier'
ENDPOINT = 'https://s3.xtremediagnostics.com'

def sign(key, msg):
    return hmac.new(key, msg.encode('utf-8'), hashlib.sha256).digest()

def upload_file(file_path, object_name):
    """Sube archivo a MinIO usando firma AWS4"""
    
    # Leer archivo
    with open(file_path, 'rb') as f:
        data = f.read()
    
    # Extensión para content-type
    ext = os.path.splitext(file_path)[1].lower()
    content_types = {
        '.png': 'image/png',
        '.jpg': 'image/jpeg',
        '.jpeg': 'image/jpeg',
        '.gif': 'image/gif',
        '.webp': 'image/webp'
    }
    content_type = content_types.get(ext, 'application/octet-stream')
    
    # Fecha
    t = datetime.datetime.utcnow()
    amz_date = t.strftime('%Y%m%dT%H%M%SZ')
    date_stamp = t.strftime('%Y%m%d')
    
    # Payload hash
    payload_hash = hashlib.sha256(data).hexdigest()
    
    # Canonical request
    method = 'PUT'
    canonical_uri = f'/{BUCKET}/{PREFIX}/{object_name}'
    canonical_querystring = ''
    
    headers = {
        'host': 's3.xtremediagnostics.com',
        'x-amz-content-sha256': payload_hash,
        'x-amz-date': amz_date,
        'content-type': content_type
    }
    
    # Canonical headers
    canonical_headers = '\n'.join([f'{k.lower()}:{v}' for k, v in headers.items()]) + '\n'
    signed_headers = ';'.join(headers.keys())
    
    # Canonical request
    canonical_request = f'{method}\n{canonical_uri}\n{canonical_querystring}\n{canonical_headers}\n{signed_headers}\n{payload_hash}'
    
    # String to sign
    credential_scope = f'{date_stamp}/us-east-1/s3/aws4_request'
    hashed_canonical = hashlib.sha256(canonical_request.encode('utf-8')).hexdigest()
    string_to_sign = f'AWS4-HMAC-SHA256\n{amz_date}\n{credential_scope}\n{hashed_canonical}'
    
    # Firma
    kSecret = f'AWS4{SECRET_KEY}'.encode('utf-8')
    kDate = sign(kSecret, date_stamp)
    kRegion = sign(kDate, 'us-east-1')
    kService = sign(kRegion, 's3')
    kSigning = sign(kService, 'aws4_request')
    signature = hmac.new(kSigning, string_to_sign.encode('utf-8'), hashlib.sha256).hexdigest()
    
    # Authorization header
    authorization_header = f'AWS4-HMAC-SHA256 Credential={ACCESS_KEY}/{credential_scope}, SignedHeaders={signed_headers}, Signature={signature}'
    
    # URL
    url = f'{ENDPOINT}{canonical_uri}'
    
    # Headers completos
    full_headers = {
        'Content-Type': content_type,
        'x-amz-content-sha256': payload_hash,
        'x-amz-date': amz_date,
        'Authorization': authorization_header
    }
    
    # Enviar request
    req = urllib.request.Request(url, data=data, method='PUT', headers=full_headers)
    
    try:
        with urllib.request.urlopen(req) as response:
            print(f'✅ Uploaded: {object_name} - Status: {response.status}')
            return True
    except urllib.error.HTTPError as e:
        print(f'❌ Error uploading {object_name}: {e.code} - {e.reason}')
        error_body = e.read().decode('utf-8') if e.fp else ''
        print(f'   Error body: {error_body[:500]}')
        return False
    except Exception as e:
        print(f'❌ Exception: {e}')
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

print('=== SUBIENDO A MINIO (URL PÚBLICA) ===')
print(f'Endpoint: {ENDPOINT}')
for f in files:
    file_path = os.path.join(tmp_dir, f)
    if os.path.exists(file_path):
        print(f'\nSubiendo: {f}')
        upload_file(file_path, f)
    else:
        print(f'❌ No encontrado: {file_path}')

print('\n=== VERIFICANDO ===')
# Listar archivos en dossier
t = datetime.datetime.utcnow()
amz_date = t.strftime('%Y%m%dT%H%M%SZ')
date_stamp = t.strftime('%Y%m%d')
payload_hash = 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'
canonical_uri = f'/{BUCKET}/{PREFIX}/'
headers = {
    'host': 's3.xtremediagnostics.com',
    'x-amz-content-sha256': payload_hash,
    'x-amz-date': amz_date
}
canonical_headers = '\n'.join([f'{k.lower()}:{v}' for k, v in headers.items()]) + '\n'
signed_headers = ';'.join(headers.keys())
canonical_request = f'GET\n{canonical_uri}\n\n{canonical_headers}\n{signed_headers}\n{payload_hash}'
credential_scope = f'{date_stamp}/us-east-1/s3/aws4_request'
hashed_canonical = hashlib.sha256(canonical_request.encode('utf-8')).hexdigest()
string_to_sign = f'AWS4-HMAC-SHA256\n{amz_date}\n{credential_scope}\n{hashed_canonical}'
kSecret = f'AWS4{SECRET_KEY}'.encode('utf-8')
kDate = sign(kSecret, date_stamp)
kRegion = sign(kDate, 'us-east-1')
kService = sign(kRegion, 's3')
kSigning = sign(kService, 'aws4_request')
signature = hmac.new(kSigning, string_to_sign.encode('utf-8'), hashlib.sha256).hexdigest()
authorization_header = f'AWS4-HMAC-SHA256 Credential={ACCESS_KEY}/{credential_scope}, SignedHeaders={signed_headers}, Signature={signature}'
url = f'{ENDPOINT}{canonical_uri}'
full_headers = {
    'x-amz-content-sha256': payload_hash,
    'x-amz-date': amz_date,
    'Authorization': authorization_header
}
req = urllib.request.Request(url, headers=full_headers)
try:
    with urllib.request.urlopen(req) as response:
        result = response.read().decode('utf-8')
        print('Contenido dossier:')
        print(result)
except Exception as e:
    print(f'Error listing: {e}')