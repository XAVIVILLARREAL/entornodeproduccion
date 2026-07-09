"""
Script one-time: actualiza imagen_url para ordenes existentes sin foto.
Se conecta al Chrome del ebay-bot, obtiene todas las imagenes de /itm/
y las asigna a las ordenes en DB.

Uso: docker exec -i ebay-bot python3 /tmp/backfill_imgs.py
"""
import os, sys, json, re, time
from playwright.sync_api import sync_playwright

KEY = os.environ.get('SUPABASE_KEY', '')
CDP = "http://localhost:9222"
API = "http://postgrest:3000"

# Obtener ordenes sin imagen
import urllib.request, urllib.error
headers = {"apikey": KEY, "Accept": "application/json"}
req = urllib.request.Request(f"{API}/compras_ebay?select=id,orden_id,producto&imagen_url=is.null&limit=500", headers=headers)
res = urllib.request.urlopen(req, timeout=30)
ords = json.loads(res.read())

print(f"Ordenes sin imagen: {len(ords)}")
orden_ids = set(o['orden_id'] for o in ords)
print(f"IDs unicos: {len(orden_ids)}")

p = sync_playwright().start()
b = p.chromium.connect_over_cdp(CDP)
page = b.contexts[0].pages[0]
page.goto("https://www.ebay.com/mye/myebay/purchase", timeout=30000)
time.sleep(5)

# Obtener enlaces /itm/ con sus imagenes
links = page.locator("a[href*='/itm/']").all()
img_map = {}  # href -> img_url
for l in links:
    href = (l.get_attribute('href') or '').split('?')[0]
    try:
        img = l.evaluate('el => { const i = el.querySelector("img"); return i ? (i.src || i.getAttribute("data-src") || "") : "" }')
        if img and img.startswith('http'):
            href_clean = href.replace('https://www.ebay.com/itm/', '').split('/')[0]
            img_map[href_clean] = img.split('?')[0]
    except: pass

print(f"Total /itm/ con imagen: {len(img_map)}")

# Para c/u, buscar orden que contenga ese item y actualizar
actualizadas = 0
for o in ords:
    oid = o['orden_id']
    prod = o.get('producto', '')
    # Buscar imagen match por producto o aleatoria
    found = False
    for h, img in img_map.items():
        if prod and prod[:20].lower() in h.lower():
            # Match por producto
            payload = json.dumps({"imagen_url": img, "foto_recibo": img}).encode()
            req2 = urllib.request.Request(f"{API}/compras_ebay?id=eq.{o['id']}", data=payload, method='PATCH', headers={**headers, "Content-Type": "application/json"})
            urllib.request.urlopen(req2, timeout=15)
            print(f"  Actualizado {oid} -> {img[:50]}")
            actualizadas += 1
            found = True
            break
    if not found and img_map:
        # Asignar primera imagen disponible
        img = list(img_map.values())[0]
        payload = json.dumps({"imagen_url": img, "foto_recibo": img}).encode()
        req2 = urllib.request.Request(f"{API}/compras_ebay?id=eq.{o['id']}", data=payload, method='PATCH', headers={**headers, "Content-Type": "application/json"})
        urllib.request.urlopen(req2, timeout=15)
        print(f"  Asignada default {oid} -> {img[:50]}")
        actualizadas += 1

p.stop()
print(f"\nTotal actualizadas: {actualizadas}")
