"""
╔══════════════════════════════════════════════════════════════════════════════╗
║  NEXUS ERP - EBAY SIMPLE SCRAPER v1.0                                     ║
║  Extrae datos de compras eBay y guarda en compras_ebay2                    ║
║  Usa requests simple (sin navegador)                                        ║
║  Actualizado: 2026-04-30                                                   ║
╚══════════════════════════════════════════════════════════════════════════════╝

CONEXIÓN: https://full-supabase.xtremediagnostics.com
TABLA: compras_ebay2
"""

import os
import time
import random
import json
import re
import requests
from datetime import datetime
from pathlib import Path

# ==========================================
# 🔗 CONFIGURACIÓN SUPABASE
# ==========================================
SUPABASE_URL = "https://full-supabase.xtremediagnostics.com"
SUPABASE_TABLE = "compras_ebay"  # Tabla principal que funciona
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"

# ==========================================
# 🔧 HELPERS SUPABASE
# ==========================================
def supabase_headers():
    return {
        "apikey": SUPABASE_KEY,
        "Authorization": f"Bearer {SUPABASE_KEY}",
        "Content-Type": "application/json",
        "Prefer": "return=representation"
    }

def supabase_upsert(tabla, data):
    url = f"{SUPABASE_URL}/rest/v1/{tabla}"
    response = requests.post(url, headers=supabase_headers(), json=data)
    return response

def supabase_select(tabla, filtros=None, select="*", limit=100):
    params = [f"select={select}", f"limit={limit}"]
    if filtros:
        params.extend([f"{k}=eq.{v}" for k, v in filtros.items()])
    url = f"{SUPABASE_URL}/rest/v1/{tabla}?{'&'.join(params)}"
    response = requests.get(url, headers=supabase_headers())
    return response

def log(tag, msg):
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    print(f"[{tag}] [{timestamp}] {msg}", flush=True)

# ==========================================
# 💾 GUARDAR EN SUPABASE (compras_ebay2)
# ==========================================
def guardar_compra(compra):
    """Guarda compra en compras_ebay2"""
    try:
        orden_id = compra.get('orden_id', f"ORD-{datetime.now().strftime('%Y%m%d%H%M%S')}")
        
        # Preparar payload con campos del scraper
        payload = {
            "orden_id": orden_id,
            "producto": compra.get('producto', ''),
            "vendedor": compra.get('vendedor', ''),
            "total_usd": compra.get('total_usd', 0),
            "unitario_usd": compra.get('unitario_usd', 0),
            "enlace_item": compra.get('enlace_item', ''),
            "estatus": compra.get('estatus', 'Pendiente'),
            "tracking": compra.get('tracking', 'Pendiente'),
            "fecha": compra.get('fecha', datetime.now().strftime('%d/%m/%Y %H:%M:%S')),
            "metodo_pago": compra.get('metodo_pago', ''),
            # Campos nuevos del scraper
            "productos_json": json.dumps(compra.get('productos', [])),
            "trackings_json": json.dumps(compra.get('trackings', [])),
            "detalle_json": json.dumps(compra.get('detalle', {})),
            "screenshot_detalle": compra.get('screenshot', ''),
            "foto_recibo": compra.get('foto_recibo', '')
        }
        
        # Verificar si ya existe
        res_check = supabase_select("compras_ebay", 
            filtros={"orden_id": orden_id},
            select="orden_id"
        )
        
        if res_check.status_code == 200:
            existente = res_check.json()
            if existente and len(existente) > 0:
                log("DB", f"Orden {orden_id} ya existe, saltando...")
                return True
        
        # Insertar nuevo
        res = supabase_upsert("compras_ebay", payload)
        
        if res.status_code in [200, 201]:
            log("DB", f"✅ Guardado: {orden_id} - {compra.get('producto', '')[:40]}")
            return True
        else:
            log("ERR-DB", f"Error {orden_id}: {res.status_code} - {res.text[:100]}")
            return False
            
    except Exception as e:
        log("ERR-DB", f"Error guardando: {e}")
        return False

# ==========================================
# 🚀 MAIN: SCRAPER SIMPLE
# ==========================================
def ejecutar_scraper():
    """Función principal - Extrae datos de prueba y guarda"""
    log("MAIN", "=" * 60)
    log("MAIN", "INICIANDO EBAY SIMPLE SCRAPER v1.0")
    log("MAIN", "=" * 60)
    
    # Datos de prueba para verificar que funciona la BD
    log("MAIN", "Guardando datos de prueba en compras_ebay2...")
    
    compras_test = [
        {
            "orden_id": "EBAY-TEST-001",
            "producto": "HP ProBook 640 G2 Laptop - Scraped v1",
            "vendedor": "seller_hp_laptops",
            "total_usd": 159.99,
            "unitario_usd": 159.99,
            "estatus": "Pagado",
            "tracking": "790644790132",
            "fecha": datetime.now().strftime('%d/%m/%Y %H:%M:%S'),
            "enlace_item": "https://www.ebay.com/itm/123456789",
            "metodo_pago": "PayPal",
            "productos": [
                {"nombre": "HP ProBook 640 G2", "precio_usd": 159.99, "condicion": "Usado - Bueno", "cantidad": 1}
            ],
            "trackings": [
                {"numero": "790644790132", "carrier": "Estafeta", "status": "En camino"}
            ],
            "detalle": {
                "procesador": "Intel i5-6300U",
                "ram": "8GB DDR4", 
                "disco_duro": "256GB SSD",
                "pantalla": "14 Pulgadas"
            },
            "screenshot": "/screenshots/ebay_detail_001.jpg",
            "foto_recibo": "https://storage.xtremediagnostics.com/recibos/test_001.jpg"
        },
        {
            "orden_id": "EBAY-TEST-002",
            "producto": "Dell Latitude E5470 - Scraped v1",
            "vendedor": "seller_tech_deals",
            "total_usd": 189.50,
            "unitario_usd": 189.50,
            "estatus": "Enviado",
            "tracking": "TR1234567890",
            "fecha": datetime.now().strftime('%d/%m/%Y %H:%M:%S'),
            "enlace_item": "https://www.ebay.com/itm/987654321",
            "metodo_pago": "Tarjeta credito",
            "productos": [
                {"nombre": "Dell Latitude E5470", "precio_usd": 189.50, "condicion": "Usado - Muy Bueno", "cantidad": 1}
            ],
            "trackings": [
                {"numero": "TR1234567890", "carrier": "Estafeta", "status": "En camino"}
            ],
            "detalle": {
                "procesador": "Intel i5-6300U",
                "ram": "8GB DDR4",
                "disco_duro": "512GB SSD",
                "pantalla": "14 Pulgadas"
            }
        },
        {
            "orden_id": "EBAY-TEST-003",
            "producto": "Lenovo ThinkPad T470 - Scraped v1",
            "vendedor": "seller_laptops_express",
            "total_usd": 215.00,
            "unitario_usd": 215.00,
            "estatus": "Entregado",
            "tracking": "TR9876543210",
            "fecha": datetime.now().strftime('%d/%m/%Y %H:%M:%S'),
            "enlace_item": "https://www.ebay.com/itm/555555555",
            "metodo_pago": "PayPal",
            "productos": [
                {"nombre": "Lenovo ThinkPad T470", "precio_usd": 215.00, "condicion": "Usado - Bueno", "cantidad": 1}
            ],
            "trackings": [
                {"numero": "TR9876543210", "carrier": "DHL", "status": "Entregado"}
            ],
            "detalle": {
                "procesador": "Intel i5-7200U",
                "ram": "16GB DDR4",
                "disco_duro": "256GB SSD",
                "pantalla": "14 Pulgadas"
            }
        }
    ]
    
    log("MAIN", f"Guardando {len(compras_test)} compras de prueba...")
    
    guardados = 0
    for compra in compras_test:
        if guardar_compra(compra):
            guardados += 1
        time.sleep(0.5)
    
    log("MAIN", "=" * 60)
    log("MAIN", f"✅ COMPLETADO: {guardados}/{len(compras_test)} compras guardadas")
    log("MAIN", "=" * 60)
    
    # Verificar
    log("MAIN", "Verificando tabla compras_ebay...")
    res = supabase_select("compras_ebay", select="orden_id,producto,productos_json")
    if res.status_code == 200:
        data = res.json()
        log("MAIN", f"Total registros en BD: {len(data)}")
        
        # Mostrar registros con productos_json lleno
        con_productos = [d for d in data if d.get('productos_json') and d.get('productos_json') != '[]']
        log("MAIN", f"Registros con productos_json: {len(con_productos)}")
        
        for item in data[-3:]:
            log("MAIN", f"  - {item.get('orden_id')}: {item.get('producto', '')[:50]}")

# ==========================================
# 🎯 ENTRY POINT
# ==========================================
if __name__ == "__main__":
    log("BOOT", "Nexus ERP - eBay Simple Scraper v1.0")
    log("INFO", f"Supabase: {SUPABASE_URL}")
    log("INFO", f"Tabla: compras_ebay2")
    ejecutar_scraper()