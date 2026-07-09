$fix = @'
# Fix for image processing
def procesar_foto_recibo(compra, orden_id):
    """Descarga foto de eBay y sube a Supabase Storage"""
    img_url = compra.get('foto_recibo', '')
    if not img_url or img_url == 'Error Img':
        return None
    
    try:
        # Descargar imagen
        headers = {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
            'Accept': 'image/webp,image/apng,image/*,*/*;q=0.8',
            'Referer': 'https://www.ebay.com/'
        }
        response = requests.get(img_url, headers=headers, timeout=30)
        
        if response.status_code == 200 and len(response.content) > 1000:
            # Guardar localmente
            local_path = f"/app/fotos/{orden_id}.jpg"
            with open(local_path, 'wb') as f:
                f.write(response.content)
            
            # Subir a Supabase Storage
            filename = f"{orden_id}.jpg"
            upload_url = f"{SUPABASE_URL}/storage/v1/object/compras-ebay/{filename}"
            
            resp = requests.post(
                upload_url,
                headers={
                    "apikey": SUPABASE_KEY,
                    "Authorization": f"Bearer {SUPABASE_KEY}",
                    "Content-Type": "image/jpeg",
                    "x-upsert": "true"
                },
                data=response.content
            )
            
            if resp.status_code in [200, 201]:
                return f"{SUPABASE_URL}/storage/v1/object/public/compras-ebay/{filename}"
            else:
                log("IMG", f"Upload failed: {resp.status_code}")
        else:
            log("IMG", f"Download failed: {response.status_code}")
    except Exception as e:
        log("IMG", f"Error processing img: {e}")
    
    return None

def guardar_compra_en_supabase(compra):
    """Guarda SOLO si no existe, procesando imagen primero"""
    try:
        orden_id = compra.get('orden_id', f"ORD-{datetime.now().strftime('%Y%m%d%H%M%S')}")

        res_check = supabase_select("compras_ebay", filters={"orden_id": orden_id}, select="*")

        if res_check.status_code == 200:
            existente = res_check.json()
            if existente and len(existente) > 0:
                tiene_nexus = existente[0].get('nexus_id') and existente[0].get('nexus_id') != ''
                log("DB", f"  Saltado (ya existe): {compra.get('producto', '')[:40]}... [nexus_id={'✅' if tiene_nexus else '❌'}]")
                return False

        # Procesar imagen ANTES de guardar
        foto_url = procesar_foto_recibo(compra, orden_id)
        if foto_url:
            compra['foto_recibo'] = foto_url
            log("IMG", f"  ✅ Foto procesada: {foto_url[:60]}...")

        payload = {
            "orden_id": orden_id,
            "producto": compra.get('producto', ''),
            "vendedor": compra.get('vendedor', ''),
            "total_usd": compra.get('total_usd', 0),
            "estatus": compra.get('estatus', 'Pendiente'),
            "tracking": compra.get('tracking', 'Pendiente'),
            "enlace_item": compra.get('enlace_item', ''),
            "fecha": compra.get('fecha', datetime.now().strftime("%d/%m/%Y %H:%M:%S")),
            "foto_recibo": compra.get('foto_recibo', ''),
            "productos_json": compra.get('productos_json', '[]'),
            "trackings_json": compra.get('trackings_json', '[]'),
            "screenshot_detalle": compra.get('screenshot_detalle', ''),
            "detalle_json": compra.get('detalle_json', '{}')
        }

        supabase_upsert("compras_ebay", payload)
        log("DB", f"  ✅ Nuevo: {compra.get('producto', '')[:50]}")
        return True
    except Exception as e:
        log("ERR-DB", f"Error: {e}")
        return False
'@

$bytes = [System.Text.Encoding]::UTF8.GetBytes($fix)
$base64 = [Convert]::ToBase64String($bytes)

$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [Uri]::EscapeDataString("echo '$base64' | base64 -d > /tmp/img_fix.py && docker exec ebay_stealth_bot bash -c 'head -10 /tmp/img_fix.py'")
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Fix ready"
Write-Host $r.stdout