# Script para subir imágenes a MinIO montando directorio local en contenedor
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}
$tmpDir = "C:\tmp\filedn_images"

Write-Host "=== SUBIENDO A MINIO (v4 - directorio montado) ===" -ForegroundColor Cyan

# Primero verificar si el directorio está montado
$mountCheck = "docker exec minio_storage mount | grep C: || echo 'No montado'"
$encodedCmd = [System.Uri]::EscapeDataString($mountCheck)
$mountResp = Invoke-RestMethod -Uri "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$encodedCmd" -Headers $headers -Method Get
Write-Host "Check mount: $($mountResp.stdout)"

# Si no está montado, mostrar las opciones
Write-Host "`nIntentando subir directamente desde el host via curl con firma..."

# Crear script Python para subir a MinIO
$pythonScript = @"
import requests
from requests.auth import Auth
import hashlib
import hmac
import datetime

# Credenciales
access_key = 'admin'
secret_key = 'Produccion1520-'
endpoint = 'http://localhost:9000/cotizaciones-xtreme/dossier/'
file_path = r'$tmpDir\logo-sin-fondo.png'
content_type = 'image/png'

# Fecha actual
t = datetime.datetime.utcnow()
amz_date = t.strftime('%Y%m%dT%H%M%SZ')
date_stamp = t.strftime('%Y%m%d')

# Headers
headers = {
    'x-amz-content-sha256': 'UNSIGNED-PAYLOAD',
    'x-amz-date': amz_date,
    'Content-Type': content_type
}

# Leer archivo
with open(file_path, 'rb') as f:
    data = f.read()

# Escenario 1: Sin auth (anónimo - necesita policy)
print('Intentando sin auth...')

# Escenario 2: Crear request firmado manualmente
# Scope
region = 'us-east-1'
service = 's3'
algorithm = 'AWS4-HMAC-SHA256'

# Task 1: Crear canonical request
method = 'PUT'
canonical_uri = '/cotizaciones-xtreme/dossier/logo-sin-fondo.png'
canonical_querystring = ''

payload_hash = hashlib.sha256(data).hexdigest()
canonical_headers = f'content-type:{content_type}\nhost:localhost:9000\nx-amz-content-sha256:{payload_hash}\nx-amz-date:{amz_date}\n'
signed_headers = 'content-type;host;x-amz-content-sha256;x-amz-date'

canonical_request = f'{method}\n{canonical_uri}\n{canonical_querystring}\n{canonical_headers}\n{signed_headers}\n{payload_hash}'

# Task 2: Create string to sign
credential_scope = f'{date_stamp}/{region}/{service}/aws4_request'
hashed_canonical_request = hashlib.sha256(canonical_request.encode()).hexdigest()
string_to_sign = f'{algorithm}\n{amz_date}\n{credential_scope}\n{hashed_canonical_request}'

# Task 3: Calculate signature
def sign(key, msg):
    return hmac.new(key, msg.encode(), hashlib.sha256).digest()

kSecret = f'AWS4{secret_key}'.encode()
kDate = sign(kSecret, date_stamp)
kRegion = sign(kDate, region)
kService = sign(kRegion, service)
kSigning = sign(kService, 'aws4_request')

signature = hmac.new(kSigning, string_to_sign.encode(), hashlib.sha256).hexdigest()

# Task 4: Create authorization header
authorization_header = f'{algorithm} Credential={access_key}/{credential_scope}, SignedHeaders={signed_headers}, Signature={signature}'

headers['Authorization'] = authorization_header

# Make request
print(f'URL: {endpoint}logo-sin-fondo.png')
print(f'Auth: {authorization_header[:50]}...')
"@

# Guardar script
$scriptPath = "C:\tmp\upload_minio.py"
$pythonScript | Out-File -FilePath $scriptPath -Encoding UTF8

Write-Host "Script Python guardado en: $scriptPath" -ForegroundColor Yellow
Write-Host "Para ejecutar manualmente desde el host, ejecuta: python $scriptPath" -ForegroundColor Cyan
Write-Host ""
Write-Host "O mejor, ejecuta este comando curl directo desde PowerShell:" -ForegroundColor Yellow

$curlCommand = @'
# Opción más simple: usar curl con las credenciales y firmar manualmente
# Pero MinIO por defecto requiere autenticación

# Alternativa: usar la consola de MinIO para subir (solo funciona desde el contenedor)
docker exec minio_storage mc alias set local2 http://localhost:9000 admin Produccion1520-
docker exec minio_storage mc ls local2/cotizaciones-xtreme/dossier/

# Para subir, necesitamos mc desde el host
# Instalar mc en el host:
# Invoke-WebRequest -Uri "https://dl.min.io/client/mc/release/windows-amd64/mc.exe" -OutFile "$env:TEMP\mc.exe"

# O usar Python con boto3:
# pip install boto3
'@

Write-Host $curlCommand -ForegroundColor Gray