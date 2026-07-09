#!/usr/bin/env python3
"""
Script para subir imágenes a Cloudflare R2
Uso: python upload_to_r2.py <bucket_name> <local_file> <remote_path>
"""

import boto3
from botocore.config import Config
import sys
import os

# Configuración R2
ACCOUNT_ID = "c00f175ffd87599332aa9695fe52717f"
ACCESS_KEY_ID = "566ce10e0b2d4d2a9d2d8d85a9e9a3d4"
SECRET_ACCESS_KEY = "1af7f2f5d4e44f8aa0f0b60aa9d6e2e0c0c09f1da5b5e4c1b5e7f0e5a3c1e5c"

def get_r2_client(bucket_name=None):
    """Crear cliente S3 para R2"""
    endpoint_url = f"https://{ACCOUNT_ID}.r2.cloudflarestorage.com"
    
    # Si hay bucket, agregar al endpoint
    if bucket_name:
        endpoint_url = f"https://{bucket_name}.{ACCOUNT_ID}.r2.cloudflarestorage.com"
    
    client = boto3.client(
        's3',
        endpoint_url=endpoint_url,
        aws_access_key_id=ACCESS_KEY_ID,
        aws_secret_access_key=SECRET_ACCESS_KEY,
        region_name='auto',
        config=Config(signature_version='s3v4')
    )
    return client

def list_buckets():
    """Listar buckets disponibles"""
    client = get_r2_client()
    response = client.list_buckets()
    print("Buckets disponibles:")
    for bucket in response.get('Buckets', []):
        print(f"  - {bucket['Name']}")

def upload_file(bucket_name, local_file, remote_path):
    """Subir un archivo a R2"""
    client = get_r2_client()
    
    print(f"Subiendo {local_file} -> {bucket_name}/{remote_path}")
    
    try:
        with open(local_file, 'rb') as f:
            client.put_object(
                Bucket=bucket_name,
                Key=remote_path,
                Body=f
            )
        print(f"✅ Upload exitoso: {remote_path}")
        return True
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

def download_file(bucket_name, remote_path, local_file):
    """Descargar un archivo desde R2"""
    client = get_r2_client()
    
    print(f"Descargando {bucket_name}/{remote_path} -> {local_file}")
    
    try:
        response = client.get_object(Bucket=bucket_name, Key=remote_path)
        with open(local_file, 'wb') as f:
            f.write(response['Body'].read())
        print(f"✅ Download exitoso: {local_file}")
        return True
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

def list_files(bucket_name, prefix=""):
    """Listar archivos en un bucket"""
    client = get_r2_client()
    
    try:
        response = client.list_objects_v2(Bucket=bucket_name, Prefix=prefix)
        objects = response.get('Contents', [])
        if not objects:
            print(f"No hay archivos en {bucket_name}/{prefix}")
        else:
            print(f"Archivos en {bucket_name}/{prefix}:")
            for obj in objects:
                size_kb = obj['Size'] / 1024
                print(f"  - {obj['Key']} ({size_kb:.1f} KB)")
        return objects
    except Exception as e:
        print(f"❌ Error: {e}")
        return []

if __name__ == "__main__":
    import argparse
    
    parser = argparse.ArgumentParser(description='R2 Storage Manager')
    parser.add_argument('action', choices=['list', 'upload', 'download', 'ls'], 
                        help='Acción a realizar')
    parser.add_argument('--bucket', '-b', help='Nombre del bucket')
    parser.add_argument('--file', '-f', help='Archivo local')
    parser.add_argument('--path', '-p', help='Ruta remota')
    parser.add_argument('--dest', '-d', help='Archivo destino (download)')
    
    args = parser.parse_args()
    
    if args.action == 'list':
        list_buckets()
    elif args.action == 'upload':
        if not args.bucket or not args.file or not args.path:
            print("Error: Se requiere --bucket, --file y --path")
            sys.exit(1)
        upload_file(args.bucket, args.file, args.path)
    elif args.action == 'download':
        if not args.bucket or not args.path or not args.dest:
            print("Error: Se requiere --bucket, --path y --dest")
            sys.exit(1)
        download_file(args.bucket, args.path, args.dest)
    elif args.action == 'ls':
        if not args.bucket:
            print("Error: Se requiere --bucket")
            sys.exit(1)
        list_files(args.bucket, args.path or "")